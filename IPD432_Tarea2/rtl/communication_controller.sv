`timescale 1ns/1ps
module communication_controller #(parameter integer GAP_TIMEOUT=100000000)(
 input logic clk,rst,rx_valid,rx_error, input logic [7:0] rx_data,
 output logic tx_valid, output logic [7:0] tx_data, input logic tx_ready,
 output logic wr_en,rd_en,mem_select,
 output logic [9:0] wr_addr,rd_addr, output logic [10:0] wr_data,
 input logic [10:0] rd_data,
 output logic core_start,output logic [7:0] core_opcode,input logic core_done,
 input logic [31:0] scalar,core_cycles,
 output logic result_en,output logic [9:0] result_addr,input logic [11:0] result_data,output logic io_clear
);
 import protocol_pkg::*;
 typedef enum logic [4:0] {SYNC1,SYNC2,OP,MEM,LENLO,LENHI,LOW,HIGH,CRCLO,CRCHI,
   PAD,RESP,READ_WAIT,READ_CAPTURE,READ_LOW,READ_HIGH,TXCRCLO,TXCRCHI,DRAIN,
   COMPUTE_START,COMPUTE_WAIT,SCALAR_BYTES} state_t;
 state_t state, next_state;
 logic [7:0] opcode,mem_id,low_byte,status,crc_low;
 logic [15:0] length,crc,send_crc;
 logic [10:0] index;
 logic [11:0] word_latch;
 logic [31:0] scalar_latch;
 logic [1:0] scalar_index;
 logic [15:0] response_length;
 logic vector_response;
 logic [2:0] header_index;
 logic [1:0] initialized;
 logic legal,is_write,selected;
 integer gap_count;
 logic abort_transaction;
 command_decoder decoder(opcode,mem_id,length,legal,is_write,selected);
 assign mem_select=selected;
 assign abort_transaction=(rx_error || gap_count==GAP_TIMEOUT-1) && state>SYNC1 && state<PAD;
 assign core_start=state==COMPUTE_START;
 assign core_opcode=opcode;
 assign io_clear=state==CRCHI&&rx_valid&&{rx_data,crc_low}==crc&&status==0&&opcode<=4;
 assign vector_response=opcode>=2&&opcode<=4;
 assign response_length=status!=0||opcode==1?16'd0:vector_response?16'd1024:16'd2;
 assign result_addr=rd_addr;
 assign result_en=rd_en&&opcode>=3&&opcode<=4;
 assign wr_addr=index[9:0];
 assign rd_addr=(state==READ_HIGH)?index[9:0]+10'd1:index[9:0];
 // Accepted words are written directly. A failed write invalidates that whole vector.
 assign wr_en=(state==HIGH && rx_valid && rx_data[7:3]==0) || state==PAD;
 assign wr_data=(state==PAD)?11'd0:{rx_data[2:0],low_byte};
 assign rd_en=(state==RESP && header_index==6 && tx_ready && status==0 && vector_response) ||
   (state==READ_HIGH && tx_ready && index!=1023);
 always_comb begin
   next_state=state;
   tx_valid=0; tx_data=0;
   case(state)
     RESP: begin
       tx_valid=1;
       case(header_index)
         0:tx_data=8'ha5; 1:tx_data=8'h5a; 2:tx_data=opcode|8'h80;
         3:tx_data=mem_id; 4:tx_data=status;
         5:tx_data=response_length[7:0];
         6:tx_data=response_length[15:8];
         default:tx_data=0;
       endcase
     end
     READ_LOW: begin tx_valid=1; tx_data=word_latch[7:0]; end
     READ_HIGH: begin tx_valid=1; tx_data={4'd0,word_latch[11:8]}; end
     SCALAR_BYTES: begin tx_valid=1; tx_data=scalar_latch[8*scalar_index+:8]; end
     TXCRCLO: begin tx_valid=1; tx_data=send_crc[7:0]; end
     TXCRCHI: begin tx_valid=1; tx_data=send_crc[15:8]; end
     default:;
   endcase
   // Next-state defaults preserve stalls and avoid inferred latches.
   if(abort_transaction) next_state=SYNC1;
   else case(state)
     SYNC1: if(rx_valid && rx_data==8'ha5) next_state=SYNC2;
     SYNC2: if(rx_valid) begin
       if(rx_data==8'h5a) next_state=OP;
       else if(rx_data!=8'ha5) next_state=SYNC1;
     end
     OP: if(rx_valid) next_state=MEM;
     MEM: if(rx_valid) next_state=LENLO;
     LENLO: if(rx_valid) next_state=LENHI;
     LENHI: if(rx_valid) next_state=LOW;
     LOW: begin
       if(!legal) next_state=RESP;
       else if(!is_write) next_state=CRCLO;
       else if(rx_valid) next_state=HIGH;
     end
     HIGH: if(rx_valid) next_state=index+1==length?CRCLO:LOW;
     CRCLO: if(rx_valid) next_state=CRCHI;
     CRCHI: if(rx_valid) begin
       if({rx_data,crc_low}!=crc || status!=0) next_state=RESP;
       else if(is_write) next_state=length<1024?PAD:RESP;
       else if(opcode==8 || opcode==2 || initialized!=2'b11) next_state=RESP;
       else next_state=COMPUTE_START;
     end
     PAD: if(index==1023) next_state=RESP;
     COMPUTE_START: next_state=COMPUTE_WAIT;
     COMPUTE_WAIT: if(core_done) next_state=RESP;
     RESP: if(tx_ready && header_index==6) begin
       if(status!=0 || opcode==1) next_state=TXCRCLO;
       else if(vector_response) next_state=READ_WAIT;
       else next_state=SCALAR_BYTES;
     end
     READ_WAIT: next_state=READ_CAPTURE;
     READ_CAPTURE: next_state=READ_LOW;
     READ_LOW: if(tx_ready) next_state=READ_HIGH;
     READ_HIGH: if(tx_ready) next_state=index==1023?TXCRCLO:READ_WAIT;
     SCALAR_BYTES: if(tx_ready && scalar_index==3) next_state=TXCRCLO;
     TXCRCLO: if(tx_ready) next_state=TXCRCHI;
     TXCRCHI: if(tx_ready) next_state=DRAIN;
     DRAIN: if(tx_ready) next_state=SYNC1;
     default: next_state=SYNC1;
   endcase
 end
 // Only this block updates the state register.
 always_ff @(posedge clk) begin
   if(rst) state<=SYNC1; else state<=next_state;
 end
 // Registered payload, status, address, and CRC datapath.
 always_ff @(posedge clk) begin
   if(rst) begin
     opcode<=0; mem_id<=0; length<=0; crc<=16'hffff;
     send_crc<=16'hffff; index<=0; initialized<=0; header_index<=0;
     status<=0; low_byte<=0; crc_low<=0; gap_count<=0; word_latch<=0;
     scalar_latch<=0; scalar_index<=0;
   end else begin
     if(rx_valid || state==SYNC1 || state>=PAD) gap_count<=0;
     else gap_count<=gap_count+1;
     if(abort_transaction) begin
       gap_count<=0;
       if(opcode==1 && mem_id<=1) initialized[selected]<=0;
     end else case(state)
       SYNC1: if(rx_valid && rx_data==8'ha5) begin opcode<=0; mem_id<=8'hff; end
       SYNC2: if(rx_valid && rx_data==8'h5a) crc<=16'hffff;
       OP: if(rx_valid) begin opcode<=rx_data; crc<=crc16(crc,rx_data); end
       MEM: if(rx_valid) begin mem_id<=rx_data; crc<=crc16(crc,rx_data); end
       LENLO: if(rx_valid) begin length[7:0]<=rx_data; crc<=crc16(crc,rx_data); end
       LENHI: if(rx_valid) begin
         length[15:8]<=rx_data; crc<=crc16(crc,rx_data); index<=0; status<=0;
       end
       LOW: begin
         if(!legal) begin status<=1; header_index<=0; send_crc<=16'hffff; end
         else if(is_write && rx_valid) begin
           initialized[selected]<=0; low_byte<=rx_data; crc<=crc16(crc,rx_data);
         end
       end
       HIGH: if(rx_valid) begin
         crc<=crc16(crc,rx_data);
         if(rx_data[7:3]!=0) status<=3;
         index<=index+1;
       end
       CRCLO: if(rx_valid) crc_low<=rx_data;
       CRCHI: if(rx_valid) begin
         header_index<=0; send_crc<=16'hffff;
         if({rx_data,crc_low}!=crc) status<=2;
         else if(status==0) begin
           if(is_write) begin
             if(length==1024) initialized[selected]<=1;
           end else begin
             index<=0;
             if(opcode==8) scalar_latch<=core_cycles;
             else if(opcode==2) begin if(!initialized[selected]) status<=4; end
             else if(initialized!=2'b11) status<=4;
           end
         end
       end
       PAD: begin index<=index+1; if(index==1023) initialized[selected]<=1; end
       COMPUTE_WAIT: if(core_done) scalar_latch<=scalar;
       RESP: if(tx_ready) begin
         if(header_index>=2) send_crc<=crc16(send_crc,tx_data);
         if(header_index==6) begin index<=0; scalar_index<=0; end
         else header_index<=header_index+1;
       end
       READ_CAPTURE: word_latch<=opcode==2?{1'b0,rd_data}:result_data;
       READ_LOW: if(tx_ready) send_crc<=crc16(send_crc,tx_data);
       READ_HIGH: if(tx_ready) begin
         send_crc<=crc16(send_crc,tx_data);
         if(index!=1023) index<=index+1;
       end
       SCALAR_BYTES: if(tx_ready) begin
         send_crc<=crc16(send_crc,tx_data);
         if(scalar_index!=3) scalar_index<=scalar_index+1;
       end
       default: ;
     endcase
   end
 end
endmodule

`timescale 1ns/1ps
module display_decimal #(parameter integer CLK_HZ=100000000)(input logic clk,rst,update,clear,
 input logic [31:0] value,output logic [6:0] seg,output logic [7:0] an,output logic dp,page_high);
 logic [39:0] bcd,work_bcd,adjusted,next_bcd;
 logic [31:0] shift;
 logic [5:0] step;
 logic converting,enabled,needs_paging;
 integer scan_count,page_count;
 logic [2:0] digit;
 logic [3:0] number;
 always_comb begin
   adjusted=work_bcd;
   for(int j=0;j<10;j++) if(adjusted[4*j+:4]>=5) adjusted[4*j+:4]=adjusted[4*j+:4]+4'd3;
   next_bcd={adjusted[38:0],shift[31]};
   number=page_high?(digit==0?bcd[35:32]:bcd[39:36]):bcd[4*digit+:4];
   an=8'hff; seg=7'b1111111; dp=1;
   if(enabled&&!converting&&(!page_high||digit<2)) begin
     an=~(8'b1<<digit);
     // seg[0]=A, ..., seg[6]=G; active low.
     case(number)
       0:seg=7'b1000000; 1:seg=7'b1111001; 2:seg=7'b0100100; 3:seg=7'b0110000;
       4:seg=7'b0011001; 5:seg=7'b0010010; 6:seg=7'b0000010; 7:seg=7'b1111000;
       8:seg=7'b0000000; 9:seg=7'b0010000; default:seg=7'b1111111;
     endcase
     if(page_high) dp=0;
   end
 end
 always_ff @(posedge clk) begin
   if(rst) begin bcd<=0; work_bcd<=0; shift<=0; step<=0; converting<=0; enabled<=0;
     needs_paging<=0; page_high<=0; page_count<=0; scan_count<=0; digit<=0; end
   else begin
     if(scan_count==CLK_HZ/8000-1) begin scan_count<=0; digit<=digit+1; end else scan_count<=scan_count+1;
     if(enabled&&needs_paging) begin
       if(page_count==CLK_HZ*2-1) begin page_count<=0; page_high<=!page_high; end else page_count<=page_count+1;
     end
     if(clear) begin enabled<=0; converting<=0; page_count<=0; page_high<=0; end
     if(update) begin shift<=value; work_bcd<=0; step<=0; converting<=1;
       enabled<=1; needs_paging<=value>=100000000; page_high<=0; page_count<=0; end
     else if(converting&&!clear) begin
       work_bcd<=next_bcd; shift<=shift<<1;
       if(step==31) begin bcd<=next_bcd; converting<=0; end else step<=step+1;
     end
   end
 end
endmodule

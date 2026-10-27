`timescale 1ns/1ps
module tb_integration #(parameter integer CORDIC_MODE=0);
 import protocol_pkg::*;
 localparam integer CPB=16;
 logic clk=0,rst=1,uart_rxd=1,uart_txd;
 logic scalar_valid,display_clear,core_start,core_done;
 logic [31:0] display_value,core_cycles,core_radicand;
 always #5 clk=~clk;
 device_core #(.CLKS_PER_BIT(CPB),.GAP_TIMEOUT(10000),.USE_CORDIC(CORDIC_MODE)) dut(.*);
 logic [7:0] monitor_data;
 logic monitor_valid,monitor_error;
 uart_rx #(.CLKS_PER_BIT(CPB)) monitor(clk,rst,uart_txd,monitor_data,monitor_valid,monitor_error);
 byte unsigned received[$];
 always @(posedge clk) begin
   if(monitor_valid) received.push_back(monitor_data);
   if(monitor_error) $fatal(1,"TX framing error");
 end
 task automatic send_byte(input byte unsigned value);
   @(negedge clk); uart_rxd=0; repeat(CPB) @(negedge clk);
   for(int j=0;j<8;j++) begin uart_rxd=value[j]; repeat(CPB) @(negedge clk); end
   uart_rxd=1; repeat(CPB) @(negedge clk);
 endtask
 function automatic logic [10:0] pattern(input int i,input int bank);
   if(i==0) return 0;
   if(i==1) return 2047;
   return (i*37+bank*311)%2048;
 endfunction
 task automatic request(input int op,bank,n,input bit corrupt=0,input bit bad_word=0);
   logic [15:0] c;
   logic [10:0] w;
   byte unsigned b;
   c=16'hffff;
   send_byte(8'ha5); send_byte(8'h5a);
   b=op; send_byte(b); c=crc16(c,b);
   b=bank; send_byte(b); c=crc16(c,b);
   b=n&255; send_byte(b); c=crc16(c,b);
   b=(n>>8)&255; send_byte(b); c=crc16(c,b);
   if(op==1) for(int i=0;i<n;i++) begin
     w=pattern(i,bank); b=w[7:0]; send_byte(b); c=crc16(c,b);
     b={5'b0,w[10:8]}; if(bad_word&&i==0) b=8'h80;
     send_byte(b); c=crc16(c,b);
   end
   if(corrupt) c=c^16'h0001;
   send_byte(c[7:0]); send_byte(c[15:8]);
 endtask
 task automatic response(input int op,bank,status,n,input int written=1024,input longint unsigned scalar_expected=0);
   logic [15:0] c,actual_crc;
   int cycles,w,expected;
   logic [31:0] scalar_actual;
   cycles=0;
   while(received.size()<9+2*n && cycles<500000) begin @(negedge clk); cycles++; end
   if(received.size()!=9+2*n) $fatal(1,"Response size %0d expected %0d",received.size(),9+2*n);
   if(received[0]!=8'ha5||received[1]!=8'h5a||received[2]!=(op|128)||received[3]!=bank||received[4]!=status||
      received[5]!=(n&255)||received[6]!=((n>>8)&255)) $fatal(1,"Bad response header");
   c=16'hffff;
   for(int i=2;i<7+2*n;i++) c=crc16(c,received[i]);
   actual_crc[7:0]=received[7+2*n]; actual_crc[15:8]=received[8+2*n];
   if(actual_crc!==c) $fatal(1,"Bad response CRC actual=%04x expected=%04x",actual_crc,c);
   for(int i=0;i<n&&op<=4;i++) begin
     w=received[7+2*i]+256*received[8+2*i];
     expected=i<written?pattern(i,bank):0;
     if(op==3||op==4) expected=int'(pattern(i,0))+int'(pattern(i,1));
     if(w!=expected) $fatal(1,"bank=%0d index=%0d received=%0d expected=%0d",bank,i,w,expected);
   end
   if(op>=5&&status==0) begin
     for(int j=0;j<4;j++) scalar_actual[8*j+:8]=received[7+j];
     if(scalar_actual!==32'(scalar_expected)) $fatal(1,"Scalar UART op=%0d actual=%0d expected=%0d",op,scalar_actual,scalar_expected);
   end
   received.delete(); repeat(CPB*2) @(negedge clk);
 endtask
 initial begin
   repeat(10) @(negedge clk); rst=0; repeat(10) @(negedge clk);
   request(2,0,0); response(2,0,4,0);
   for(int pass=0;pass<2;pass++) begin
     request(1,0,1024); response(1,0,0,0);
     request(1,1,1024); response(1,1,0,0);
     request(2,0,0); response(2,0,0,1024);
     request(2,1,0); response(2,1,0,1024);
     request(3,0,0); response(3,0,0,1024);
     request(4,0,0); response(4,0,0,1024);
     for(int op=5;op<=7;op++) begin
       request(op,0,0); response(op,0,0,2,1024,reduction(op));
       request(8,0,0); response(8,0,0,2,1024,op==6?5146:5120);
     end
   end
   request(1,0,3); response(1,0,0,0);
   request(2,0,0); response(2,0,0,1024,3);
   request(2,1,0); response(2,1,0,1024);
   request(1,0,3,1); response(1,0,2,0);
   request(2,0,0); response(2,0,4,0);
   request(1,0,1,0,1); response(1,0,3,0);
   request(1,0,1024); response(1,0,0,0);
   request(2,0,0); response(2,0,0,1024);
   // Truncated request must recover without reset.
   send_byte(8'ha5); send_byte(8'h5a); send_byte(1);
   repeat(11000) @(negedge clk);
   request(2,1,0); response(2,1,0,1024);
   $display("PASS integration: write/read, sum/average, Manhattan/Euclidean/dot, hardware counters, errors and consecutive operations");
   $finish;
 end
 function automatic longint unsigned reduction(input int op);
   longint unsigned acc,x,lo,hi,mid;
   int a,b;
   acc=0;
   for(int i=0;i<1024;i++) begin
     a=pattern(i,0); b=pattern(i,1);
     if(op==5) acc+=a>=b?a-b:b-a;
     if(op==6) acc+=(a-b)*(a-b);
     if(op==7) acc+=a*b;
   end
   if(op!=6) return acc;
   x=acc<<16; lo=0; hi=16777216;
   while(lo+1<hi) begin mid=(lo+hi)/2; if(mid*mid<=x) lo=mid; else hi=mid; end
   return lo;
 endfunction
 initial begin #100000000; $fatal(1,"Global timeout"); end
endmodule

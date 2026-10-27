`timescale 1ns/1ps
module tb_display;
 logic clk=0,rst=1,update=0,clear=0;
 logic [31:0] value=0;
 logic [6:0] seg;
 logic [7:0] an;
 logic dp,page_high;
 always #5 clk=~clk;
 display_decimal #(.CLK_HZ(8000)) dut(.*);
 longint unsigned decoded;
 initial begin
   repeat(5) @(negedge clk); rst=0;
   for(int k=0;k<4;k++) begin
     case(k) 0:value=0; 1:value=2096128; 2:value=65504; 3:value=4290774016; endcase
     update=1; @(negedge clk); update=0; repeat(34) @(negedge clk);
     decoded=0;
     for(int j=9;j>=0;j--) decoded=decoded*10+dut.bcd[4*j+:4];
     if(decoded!=value) $fatal(1,"BCD mismatch %0d vs %0d",decoded,value);
     if(an==255||page_high) $fatal(1,"Display disabled");
   end
   repeat(16000) @(negedge clk);
   if(!page_high) $fatal(1,"Ten-digit high page missing");
   repeat(10) @(negedge clk);
   clear=1; @(negedge clk); clear=0; @(negedge clk);
   if(an!=255) $fatal(1,"Display did not blank");
   $display("PASS display: decimal conversion including 4290774016, two-page full result, clear"); $finish;
 end
endmodule

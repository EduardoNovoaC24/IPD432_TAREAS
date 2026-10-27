`timescale 1ns/1ps
module tb_bram;
 logic clk=0,wr_en=0,rd_en=0,mem_select=0;
 logic [9:0] wr_addr=0,rd_addr=0;
 logic [10:0] wr_data=0,rd_data;
 logic compute_en=0;
 logic [9:0] compute_addr=0;
 logic [10:0] a_data,b_data;
 always #5 clk=~clk;
 bram_controller dut(.*);
 initial begin
   for(int b=0;b<2;b++) begin
     @(negedge clk); mem_select=b;
     for(int i=0;i<1024;i++) begin wr_en=1; wr_addr=i; wr_data=(i*7+b*511)%2048; @(negedge clk); end
     wr_en=0;
   end
   for(int b=0;b<2;b++) begin
     mem_select=b;
     for(int i=0;i<1024;i++) begin
       rd_en=1; rd_addr=i; @(negedge clk);
       if(rd_data!==11'((i*7+b*511)%2048)) $fatal(1,"BRAM mismatch bank %0d addr %0d",b,i);
     end
   end
   $display("PASS BRAM: 1024x11 both banks, synchronous read latency"); $finish;
 end
endmodule

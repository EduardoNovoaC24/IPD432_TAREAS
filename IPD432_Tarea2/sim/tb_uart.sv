`timescale 1ns/1ps
module tb_uart;
 localparam integer CPB=16;
 logic clk=0,rst=1,rx=1,valid=0,ready,tx;
 logic [7:0] data=0,rx_data;
 logic rx_valid,framing_error;
 int rx_count=0;
 always #5 clk=~clk;
 uart_tx #(.CLKS_PER_BIT(CPB)) transmitter(clk,rst,valid,data,ready,tx);
 uart_rx #(.CLKS_PER_BIT(CPB)) receiver(clk,rst,rx,rx_data,rx_valid,framing_error);
 task automatic receive_byte(input byte unsigned b,input bit stop=1);
   @(negedge clk); rx=0; repeat(CPB) @(negedge clk);
   for(int i=0;i<8;i++) begin rx=b[i]; repeat(CPB) @(negedge clk); end
   rx=stop; repeat(CPB) @(negedge clk); rx=1; repeat(CPB) @(negedge clk);
 endtask
 byte unsigned expected;
 bit expect_error=0,error_seen=0;
 always @(posedge clk) begin
   if(rx_valid) begin if(expect_error||rx_data!==expected) $fatal(1,"RX mismatch"); rx_count++; end
   if(framing_error) error_seen=1;
 end
 initial begin
   repeat(10) @(negedge clk); rst=0; repeat(10) @(negedge clk);
   for(int b=0;b<256;b++) begin expected=b; receive_byte(b); end
   if(rx_count!=256) $fatal(1,"RX count");
   expect_error=1; receive_byte(8'h55,0); if(!error_seen) $fatal(1,"Framing error not detected");
   // Independently sample TX wire; avoids relying solely on matching RX and TX bugs.
   for(int b=0;b<256;b++) begin
     wait(ready); @(negedge clk); data=b; valid=1; @(negedge clk); valid=0;
     repeat(CPB/2) @(negedge clk); if(tx!==0) $fatal(1,"TX start");
     for(int i=0;i<8;i++) begin repeat(CPB) @(negedge clk); if(tx!==data[i]) $fatal(1,"TX data"); end
     repeat(CPB) @(negedge clk); if(tx!==1) $fatal(1,"TX stop");
     wait(ready);
   end
   $display("PASS UART: RX/TX all 256 bytes; framing error"); $finish;
 end
 initial begin #2000000; $fatal(1,"timeout UART"); end
endmodule

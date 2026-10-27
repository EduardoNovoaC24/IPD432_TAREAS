`timescale 1ns/1ps
module tb_processing #(parameter integer CORDIC_MODE=0);
 logic clk=0,rst=1,start=0;
 always #5 clk=~clk;
 logic [7:0] opcode=3;
 logic busy,done,mem_en,result_en=0,scalar_valid,display_clear;
 logic [9:0] mem_addr,result_addr=0;
 logic [10:0] a_data=0,b_data=0,A[0:1023],B[0:1023];
 logic [11:0] result_data;
 logic [31:0] scalar,cycles,radicand_debug,display_value;
 processing_core #(.USE_CORDIC(CORDIC_MODE)) dut(.*);
 always @(posedge clk) if(mem_en) begin a_data<=A[mem_addr]; b_data<=B[mem_addr]; end
 longint unsigned expected_acc,expected_sqrt,rad;
 int elapsed;
 function automatic longint unsigned isqrt(input longint unsigned x);
   longint unsigned lo,hi,mid;
   lo=0; hi=16777216;
   while(lo+1<hi) begin mid=(lo+hi)/2; if(mid*mid<=x) lo=mid; else hi=mid; end
   return lo;
 endfunction
 initial begin
   repeat(5) @(negedge clk); rst=0;
   for(int pattern=0;pattern<6;pattern++) begin
     for(int i=0;i<1024;i++) begin
       case(pattern)
         0:begin A[i]=0; B[i]=0; end
         1:begin A[i]=2047; B[i]=2047; end
         2:begin A[i]=2047; B[i]=0; end
         3:begin A[i]=i%2?2047:0; B[i]=i%2?0:2047; end
         4:begin A[i]=$urandom_range(0,2047); B[i]=$urandom_range(0,2047); end
         5:begin A[i]=i==1023?1:0; B[i]=0; end
       endcase
     end
     for(int op=3;op<=7;op++) begin
       opcode=op; expected_acc=0;
       for(int i=0;i<1024;i++) begin
         if(op==5) expected_acc+=A[i]>=B[i]?A[i]-B[i]:B[i]-A[i];
         if(op==6) expected_acc+=(int'(A[i])-int'(B[i]))*(int'(A[i])-int'(B[i]));
         if(op==7) expected_acc+=int'(A[i])*int'(B[i]);
       end
       @(negedge clk); start=1; @(negedge clk); start=0; elapsed=0;
       while(!done&&elapsed<6000) begin @(negedge clk); elapsed++; end
       if(!done||cycles!=(op==6?5146:5120)||elapsed!=int'(cycles))
         $fatal(1,"Latency op=%0d cycles=%0d elapsed=%0d",op,cycles,elapsed);
       if(op<=4) begin
         result_en=1;
         for(int i=0;i<1024;i++) begin result_addr=i; @(negedge clk);
           if(result_data!==12'(int'(A[i])+int'(B[i]))) $fatal(1,"Vector operation %0d index %0d",op,i);
         end
         result_en=0;
       end else begin
         if(op==6) begin rad=expected_acc<<16; expected_sqrt=isqrt(rad); end
         else expected_sqrt=expected_acc;
         if(scalar!==32'(expected_sqrt)) $fatal(1,"Scalar op=%0d actual=%0d expected=%0d",op,scalar,expected_sqrt);
       end
       $display("MEASURE pattern=%0d op=%0d cycles=%0d scalar=%0d",pattern,op,cycles,scalar);
     end
   end
   $display("PASS processing: all five operations, six patterns, exact numeric and cycle checks"); $finish;
 end
 initial begin #10000000; $fatal(1,"Processing timeout"); end
endmodule

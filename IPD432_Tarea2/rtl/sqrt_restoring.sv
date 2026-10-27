`timescale 1ns/1ps
// Radix-4 restoring sqrt. 24 iterations after start; unsigned floor(sqrt(x)).
module sqrt_restoring(input logic clk,rst,start,input logic [47:0] radicand,
 output logic busy,done,output logic [23:0] root);
 logic [47:0] shift;
 logic [49:0] remainder,expanded,trial,next_rem;
 logic [23:0] partial,next_root;
 logic [4:0] step;
 always_comb begin
   expanded=(remainder<<2)|{48'd0,shift[47:46]};
   trial=({26'd0,partial}<<2)|50'd1;
   next_root=partial<<1; next_rem=expanded;
   if(expanded>=trial) begin next_rem=expanded-trial; next_root=(partial<<1)|24'd1; end
 end
 always_ff @(posedge clk) begin
   if(rst) begin busy<=0; done<=0; root<=0; shift<=0; remainder<=0; partial<=0; step<=0; end
   else begin
     done<=0;
     if(start&&!busy) begin busy<=1; shift<=radicand; remainder<=0; partial<=0; step<=0; end
     else if(busy) begin
       shift<=shift<<2; remainder<=next_rem; partial<=next_root;
       if(step==23) begin root<=next_root; busy<=0; done<=1; end else step<=step+1;
     end
   end
 end
endmodule

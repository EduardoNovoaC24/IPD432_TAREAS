`timescale 1ns/1ps
module uart_rx #(parameter integer CLKS_PER_BIT=868)(
  input logic clk,rst,rx, output logic [7:0] data,
  output logic valid, framing_error
);
  (* ASYNC_REG="TRUE" *) logic [1:0] sync_rx=2'b11;
  always_ff @(posedge clk) sync_rx <= {sync_rx[0],rx};
  typedef enum logic [1:0] {IDLE,START,DATA,STOP} state_t;
  state_t state,next_state;
  integer count;
  logic [2:0] bit_index;
  logic [7:0] shift;
  always_comb begin
    next_state=state;
    case(state)
      IDLE: if(!sync_rx[1]) next_state=START;
      START: if(count==0) next_state=sync_rx[1]?IDLE:DATA;
      DATA: if(count==0 && bit_index==7) next_state=STOP;
      STOP: if(count==0) next_state=IDLE;
      default: next_state=IDLE;
    endcase
  end
  always_ff @(posedge clk) begin
    if(rst) state<=IDLE; else state<=next_state;
  end
  always_ff @(posedge clk) begin
    if(rst) begin count<=0; bit_index<=0; shift<=0; data<=0; valid<=0; framing_error<=0; end
    else begin
      valid<=0; framing_error<=0;
      case(state)
        IDLE: if(!sync_rx[1]) count<=CLKS_PER_BIT/2-1;
        START: if(count!=0) count<=count-1;
          else if(!sync_rx[1]) begin count<=CLKS_PER_BIT-1; bit_index<=0; end
        DATA: if(count!=0) count<=count-1;
          else begin
            shift[bit_index]<=sync_rx[1]; count<=CLKS_PER_BIT-1;
            if(bit_index!=7) bit_index<=bit_index+1;
          end
        STOP: if(count!=0) count<=count-1;
          else begin
            if(sync_rx[1]) begin data<=shift; valid<=1; end
            else framing_error<=1;
          end
        default: ;
      endcase
    end
  end
endmodule

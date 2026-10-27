`timescale 1ns/1ps
package protocol_pkg;
  function automatic logic [15:0] crc16(input logic [15:0] crc, input logic [7:0] data);
    logic [15:0] c;
    c = crc ^ {data,8'h00};
    for (int i=0;i<8;i++) c = c[15] ? (c << 1)^16'h1021 : c << 1;
    return c;
  endfunction
endpackage

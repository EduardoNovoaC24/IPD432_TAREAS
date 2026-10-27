function crc = fpga_crc16(bytes)
% CRC-16/CCITT-FALSE, init FFFF, polynomial 1021, no reflection or final XOR.
crc=uint16(65535);
for value=uint8(bytes(:).')
    crc=bitxor(crc,bitshift(uint16(value),8));
    for bit=1:8
        high=bitget(crc,16);
        crc=bitshift(crc,1);
        if high, crc=bitxor(crc,uint16(hex2dec('1021'))); end
    end
end
end

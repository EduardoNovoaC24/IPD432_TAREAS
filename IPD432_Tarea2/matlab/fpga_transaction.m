function payload = fpga_transaction(op,memory,COM_port,bytes,count)
switch upper(string(memory))
    case "BRAMA", bank=uint8(0);
    case "BRAMB", bank=uint8(1);
    otherwise, error('IPD432:Memory','Memory must be BRAMA or BRAMB.');
end
header=uint8([op bank bitand(uint16(count),255) bitshift(uint16(count),-8)]);
body=[header uint8(bytes(:).')];
crc=fpga_crc16(body);
frame=[uint8([165 90]) body uint8(bitand(crc,255)) uint8(bitshift(crc,-8))];
try
    port=serialport(string(COM_port),115200,'DataBits',8,'Parity','none','StopBits',1,'Timeout',5);
catch exception
    error('IPD432:Port','Cannot open %s: %s',string(COM_port),exception.message);
end
cleanup=onCleanup(@() delete(port)); %#ok<NASGU>
port.FlowControl='none';
flush(port);
try
    write(port,frame,'uint8');
    response=read_exact(port,7);
    if ~isequal(response(1:4),uint8([165 90 bitor(uint8(op),uint8(128)) bank]))
        error('IPD432:Protocol','Unexpected response sync, opcode or memory.');
    end
    n=double(response(6))+256*double(response(7));
    if n>1024 || (op==1 && n~=0) || (response(5)~=0 && n~=0)
        error('IPD432:Protocol','Invalid response length %d.',n);
    end
    tail=read_exact(port,2*n+2);
    expected=fpga_crc16([response(3:7) tail(1:end-2)]);
    actual=uint16(tail(end-1))+bitshift(uint16(tail(end)),8);
    if expected~=actual, error('IPD432:CRC','Response CRC mismatch. Repeat the transaction.'); end
    if response(5)~=0
        reasons={'Invalid command/header','Request CRC mismatch','Word exceeds 11 bits','Vector not initialized or invalidated by failed write'};
        code=double(response(5));
        if code<=numel(reasons), reason=reasons{code}; else, reason='Unknown device status'; end
        error('IPD432:Device','FPGA error %d: %s.',code,reason);
    end
    expected_length=2;
    if op==1, expected_length=0; elseif op>=2 && op<=4, expected_length=1024; end
    if n~=expected_length, error('IPD432:Protocol','Unexpected response length for opcode %d.',op); end
    payload=tail(1:end-2);
catch exception
    if startsWith(exception.identifier,'IPD432:'), rethrow(exception); end
    error('IPD432:Communication','UART transaction on %s failed: %s. Check bitstream, port and connection.',string(COM_port),exception.message);
end
end

function bytes=read_exact(port,count)
bytes=uint8(read(port,count,'uint8'));
bytes=bytes(:).';
if numel(bytes)~=count
    error('IPD432:Timeout','Received %d of %d expected bytes. A truncated write invalidates its vector; resend it.',numel(bytes),count);
end
end

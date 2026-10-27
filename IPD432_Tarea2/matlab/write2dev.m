function write2dev(file, memory, COM_port)
%WRITE2DEV Validate a text vector, write FPGA BRAM and wait for CRC-checked ACK.
text = strtrim(fileread(file));
if isempty(text), error('IPD432:Input','The vector must contain 1 to 1024 elements.'); end
lines = splitlines(string(text));
if numel(lines)>1024 || any(cellfun(@isempty,regexp(cellstr(lines),'^\s*\d+\s*$','once')))
    error('IPD432:Input','Expected at most 1024 lines, each with one unsigned integer.');
end
values = str2double(lines);
if any(~isfinite(values) | values<0 | values>2047 | values~=fix(values))
    error('IPD432:Input','Each element must be an integer in [0,2047].');
end
words = uint16(values(:));
payload = zeros(1,2*numel(words),'uint8');
payload(1:2:end)=uint8(bitand(words,255));
payload(2:2:end)=uint8(bitshift(words,-8));
fpga_transaction(1,memory,COM_port,payload,numel(words));
end

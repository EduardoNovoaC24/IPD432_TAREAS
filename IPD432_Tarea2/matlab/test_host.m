function test_host
% Offline checks. Does not imply FPGA validation.
assert(fpga_crc16(uint8('123456789'))==uint16(hex2dec('29B1')));
values=uint16([0;1;255;256;1024;2047]);
bytes=zeros(1,2*numel(values),'uint8');
bytes(1:2:end)=uint8(bitand(values,255));
bytes(2:2:end)=uint8(bitshift(values,-8));
decoded=uint16(bytes(1:2:end))+bitshift(uint16(bytes(2:2:end)),8);
assert(isequal(values,decoded(:)));
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s')); %#ok<NASGU>
cases={'2048','-1','1.5','1 2','','NaN',strjoin(repmat({'0'},1025,1),newline)};
for i=1:numel(cases)
    filename=fullfile(folder,'invalid.txt'); fid=fopen(filename,'w'); fprintf(fid,'%s',cases{i}); fclose(fid);
    rejected=false;
    try, write2dev(filename,'BRAMA','INVALID_PORT');
    catch exception, rejected=strcmp(exception.identifier,'IPD432:Input'); end
    assert(rejected,'Invalid file must fail before opening serial port');
end
disp('PASS MATLAB offline: CRC, 11-bit serialization, invalid input validation');
end

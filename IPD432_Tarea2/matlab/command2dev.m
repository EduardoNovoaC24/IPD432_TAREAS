function result=command2dev(command,varargin)
% Hardware operations: readVec(bank,COM), others(COM). Scaling is wire format.
commands=["readVec","sumVec","avgVec","manDist","eucDist","dotProd","getCycles"];
index=find(strcmpi(string(command),commands),1);
if isempty(index), error('IPD432:Command','Unsupported command: %s',string(command)); end
op=index+1;
if op==2
    if numel(varargin)~=2, error('IPD432:Arguments','readVec requires memory and COM port.'); end
    memory=varargin{1}; COM_port=varargin{2};
else
    if numel(varargin)~=1, error('IPD432:Arguments','This operation requires only the COM port.'); end
    memory='BRAMA'; COM_port=varargin{1}; % Protocol bank 0 is reserved for two-bank operations.
end
payload=fpga_transaction(op,memory,COM_port,uint8([]),0);
if op<=4
    words=uint16(payload(1:2:end))+bitshift(uint16(payload(2:2:end)),8);
    result=double(words(:));
    if numel(result)~=1024, error('IPD432:Protocol','Invalid vector size.'); end
    if op==2 && any(result>2047), error('IPD432:Protocol','Non-11-bit memory data.'); end
    if op>=3 && any(result>4094), error('IPD432:Protocol','Non-12-bit sum data.'); end
    if op==4, result=result/2; end % Q11.1 numerator is computed in FPGA.
else
    result=sum(double(payload(:)).*256.^(0:3)');
    if op==6, result=result/256; end % Unsigned Q16.8, floor quantization in FPGA.
end
end

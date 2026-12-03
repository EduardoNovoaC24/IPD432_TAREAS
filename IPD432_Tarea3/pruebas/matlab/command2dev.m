function resultado = command2dev(operacion, varargin)
% Conserva las llamadas del script base. ReadVec agrega el banco.
switch lower(string(operacion))
    case "readvec"
        banco = upper(string(varargin{1}));
        COM_port = varargin{2};
        switch banco
            case "BRAMA"
                comando = 3;
            case "BRAMB"
                comando = 4;
            otherwise
                error('Banco desconocido. Use BRAMA o BRAMB.');
        end
        bytesPorPalabra = 2;
        palabras = COM_port.N;
    case "sumvec"
        COM_port = varargin{1};
        comando = 5;
        bytesPorPalabra = 2;
        palabras = COM_port.N;
    case "mandist"
        COM_port = varargin{1};
        comando = 6;
        bytesPorPalabra = 4;
        palabras = 1;
    case "dotproduct"
        COM_port = varargin{1};
        comando = 7;
        bytesPorPalabra = 4;
        palabras = 1;
    otherwise
        error('Operación desconocida: %s', operacion);
end

write(COM_port.serial, uint8(comando), "uint8");
cantidad = palabras * bytesPorPalabra;
recibidos = read(COM_port.serial, cantidad, "uint8");
assert(numel(recibidos) == cantidad, 'Respuesta incompleta de la placa.');
bytes = reshape(double(recibidos), bytesPorPalabra, palabras);
resultado = (256.^(0:bytesPorPalabra-1) * bytes).';
end

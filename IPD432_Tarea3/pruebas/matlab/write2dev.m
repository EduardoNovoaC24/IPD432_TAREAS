function write2dev(archivo, banco, COM_port)
% Envía N palabras completas. El byte bajo se transmite primero.
datos = readmatrix(archivo);
assert(iscolumn(datos) && numel(datos) == COM_port.N, ...
    'El archivo debe contener una columna de N elementos.');
assert(all(isfinite(datos) & datos == fix(datos) & datos >= 0 & datos < 2^COM_port.W), ...
    'Hay elementos que no caben en el ancho sin signo seleccionado.');

switch upper(string(banco))
    case "BRAMA"
        comando = uint8(1);
    case "BRAMB"
        comando = uint8(2);
    otherwise
        error('Banco desconocido. Use BRAMA o BRAMB.');
end

datos = uint16(datos(:).');
bytes = zeros(1, 2*numel(datos), 'uint8');
bytes(1:2:end) = uint8(bitand(datos, uint16(255)));
bytes(2:2:end) = uint8(bitshift(datos, -8));
write(COM_port.serial, [comando, bytes], "uint8");
confirmacion = read(COM_port.serial, 1, "uint8");
assert(isscalar(confirmacion) && confirmacion == 170, ...
    'La placa no confirmó la carga del vector.');
end

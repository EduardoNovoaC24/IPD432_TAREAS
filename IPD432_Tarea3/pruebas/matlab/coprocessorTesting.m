
clear;
N_ELEMENTS = 256;
BIT_WIDTH = 10;
CON_PRODUCTO = true;
PUERTO = "COM10";

COM_port.serial = serialport(PUERTO, 115200, "Timeout", 10);
COM_port.N = N_ELEMENTS;
COM_port.W = BIT_WIDTH;
flush(COM_port.serial);

A = randi([0, 2^BIT_WIDTH-1], N_ELEMENTS, 1);
B = randi([0, 2^BIT_WIDTH-1], N_ELEMENTS, 1);
writematrix(A, 'VectorA.txt');
writematrix(B, 'VectorB.txt');

sumVec_host = A+B;
man_host = sum(abs(A-B));

write2dev('VectorA.txt', 'BRAMA', COM_port);
write2dev('VectorB.txt', 'BRAMB', COM_port);
VecA_device = command2dev('readVec', 'BRAMA', COM_port);
VecB_device = command2dev('readVec', 'BRAMB', COM_port);
sumVec_device = command2dev('sumVec', COM_port);
man_device = command2dev('manDist', COM_port);

assert(isequal(A, VecA_device), 'ReadVec de A difiere de lo enviado.');
assert(isequal(B, VecB_device), 'ReadVec de B difiere de lo enviado.');
assert(isequal(sumVec_host, sumVec_device), 'La suma difiere de la referencia.');
assert(man_host == man_device, 'Manhattan difiere de la referencia.');

if CON_PRODUCTO
    dot_host = sum(A .* B);
    dot_device = command2dev('dotProduct', COM_port);
    assert(dot_host == dot_device, 'El producto punto difiere de la referencia.');
    fprintf('PASS producto punto = %.0f\n', dot_device);
end
fprintf('PASS A, B, suma y Manhattan = %.0f\n', man_device);
clear COM_port;

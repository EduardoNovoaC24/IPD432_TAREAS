clearvars -except COM_port;
%% Configuracion de entorno global
N_ELEMENTS=1024; BIT_WIDTH=11;
if ~exist('COM_port','var')||strlength(string(COM_port))==0
    COM_port=input('Puerto USB-UART (por ejemplo COM10): ','s');
end
for iteration=1:3
    A=randi([0 2^BIT_WIDTH-1],N_ELEMENTS,1);
    B=randi([0 2^BIT_WIDTH-1],N_ELEMENTS,1);
    A(1:5)=[0;2047;255;256;1024]; B(1:5)=[2047;0;256;255;1023];
    h=fopen('VectorA.txt','w'); assert(h~=-1); fprintf(h,'%i\n',A); fclose(h);
    h=fopen('VectorB.txt','w'); assert(h~=-1); fprintf(h,'%i\n',B); fclose(h);
    %% Resultados de referencia del host
    sumVec_host=A+B; avgVec_host=(A+B)/2;
    man_host=sum(abs(A-B)); euc_host=sqrt(sum((A-B).^2)); dot_host=dot(A,B);
    %% Operaciones realizadas por el hardware
    write2dev('VectorA.txt','BRAMA',COM_port);
    write2dev('VectorB.txt','BRAMB',COM_port);
    VecA_device=command2dev('readVec','BRAMA',COM_port);
    VecB_device=command2dev('readVec','BRAMB',COM_port);
    sumVec_device=command2dev('sumVec',COM_port);
    avgVec_device=command2dev('avgVec',COM_port);
    man_device=command2dev('manDist',COM_port);
    euc_device=command2dev('eucDist',COM_port);
    dot_device=command2dev('dotProd',COM_port);
    %% Validacion: comparar cada elemento, sin cancelacion de errores
    valid_A=isequal(A,VecA_device); valid_B=isequal(B,VecB_device);
    sumVec_diff=max(abs(sumVec_host-sumVec_device));
    avgVec_diff=max(abs(avgVec_host-avgVec_device));
    man_diff=man_host-man_device; euc_diff=euc_host-euc_device; dot_diff=dot_host-dot_device;
    assert(valid_A&&valid_B&&sumVec_diff==0&&avgVec_diff==0&&man_diff==0&&dot_diff==0);
    assert(euc_device==floor(euc_host*256)/256,'Euclidean fixed-point mismatch');
    assert(euc_diff>=0&&euc_diff<1/256+1e-10);
    fprintf('PASS iteration %d: memories, sum, average, Manhattan, Euclidean Q16.8, dot. Euc error=%.9f\n',iteration,euc_diff);
end

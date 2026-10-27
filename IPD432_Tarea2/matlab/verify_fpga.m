function measurements=verify_fpga(COM_port,output_file)
% Real-board full-range acceptance and hardware cycle-counter acquisition.
if nargin<2, output_file='hardware_measurements.csv'; end
rng(432,'twister');
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s')); %#ok<NASGU>
measurements=table('Size',[0 7],'VariableTypes',{'double','string','double','double','double','double','double'},...
 'VariableNames',{'pattern','operation','cycles','expected_cycles','result','max_error','pass'});
ops=["sumVec","avgVec","manDist","eucDist","dotProd"];
for pattern=1:7
    A=randi([0 2047],1024,1); B=randi([0 2047],1024,1);
    switch pattern
        case 1, A(:)=0; B(:)=0;
        case 2, A(:)=2047; B(:)=2047;
        case 3, A(:)=2047; B(:)=0;
        case 4, A=repmat([0;2047],512,1); B=2047-A;
        case 5, A=mod((0:1023)'*37,2048); B=flipud(A);
        case 6, A(:)=0; B(:)=0; A(end)=1;
    end
    fileA=fullfile(folder,'VectorA.txt'); fileB=fullfile(folder,'VectorB.txt');
    save_vector(fileA,A); save_vector(fileB,B);
    write2dev(fileA,'BRAMA',COM_port); write2dev(fileB,'BRAMB',COM_port);
    assert(isequal(command2dev('readVec','BRAMA',COM_port),A));
    assert(isequal(command2dev('readVec','BRAMB',COM_port),B));
    expected={A+B,(A+B)/2,sum(abs(A-B)),floor(sqrt(sum((A-B).^2))*256)/256,dot(A,B)};
    for op=1:5
        actual=command2dev(ops(op),COM_port);
        cycles=command2dev('getCycles',COM_port);
        expected_cycles=5120+26*(op==4);
        err=max(abs(actual(:)-expected{op}(:)));
        assert(err==0&&cycles==expected_cycles,'Failure pattern=%d operation=%s',pattern,ops(op));
        true_error=err;
        if op==4, true_error=sqrt(sum((A-B).^2))-actual; end
        measurements(end+1,:)={pattern,ops(op),cycles,expected_cycles,double(actual(1)),true_error,1}; %#ok<AGROW>
        fprintf('PASS FPGA pattern=%d operation=%s cycles=%d result=%g error=%g\n',pattern,ops(op),cycles,actual(1),true_error);
    end
end
% Short writes zero-pad; operations still consume exactly 1024 pairs.
save_vector(fileA,[0;256;2047]); write2dev(fileA,'BRAMA',COM_port);
assert(isequal(command2dev('readVec','BRAMA',COM_port),[0;256;2047;zeros(1021,1)]));
assert(isequal(command2dev('readVec','BRAMB',COM_port),B));
writetable(measurements,output_file);
fprintf('ALL REAL FPGA TESTS PASSED: 35 calculations, seven patterns, reads, short write, isolation, exact hardware cycles\n');
end
function save_vector(filename,values)
fid=fopen(filename,'w'); assert(fid~=-1); cleanup=onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid,'%d\n',values);
end

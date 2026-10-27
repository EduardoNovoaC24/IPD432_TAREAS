function result=demo_display(COM_port)
% Display the maximum exact dot product on the actual board (two decimal pages).
folder=tempname; mkdir(folder); cleanup=onCleanup(@() rmdir(folder,'s')); %#ok<NASGU>
file=fullfile(folder,'max_vector.txt');
writematrix(repmat(2047,1024,1),file);
write2dev(file,'BRAMA',COM_port); write2dev(file,'BRAMB',COM_port);
result=command2dev('dotProd',COM_port);
assert(result==4290774016,'Maximum dot product mismatch');
fprintf('Display demo: exact DotProd = %.0f. Low page 90774016; high page 42 with LED0.\n',result);
end

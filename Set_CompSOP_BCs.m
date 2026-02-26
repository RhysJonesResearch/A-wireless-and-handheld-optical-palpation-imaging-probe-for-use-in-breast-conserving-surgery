% CompSOP Boundary Conditions
% Idea is to have CAE model for the specific probe/layer/modelling options,
% generate .inp file, then edit that for each scan
% Can have this script submit job and import results too
%%
Lp = dist_map;
L0 = LT; 
ImSize = [config.ImSize(2),config.ImSize(1)]; % changed to [X,Y]
FOV_mm = [config.FOV_mm(2),config.FOV_mm(1)];
SPACING_mm_pix = [config.SPACING_mm_pix(2),config.SPACING_mm_pix(1)];

%% Config
ImpElementSize = 0.1; % element size of imprint surface in mm
ImpSize = [40,40]; % dimensions of imprint surface in mm
format_path = 'F:\\Rhys\\AbaqusModels\\Comp_SOP_2\\Model.inp';
inp_path = ['F:\\Rhys\\AbaqusModels\\Comp_SOP_2\\',inp_name,'.inp']; % file name for new .inp file, set in PreProcessing
work_path = 'F:\\Rhys\\MATLAB Workspace\\';

%% Import Node ID and Coords
% Gives NC as a matrix with rows [Node ID, X, Y, Z]
opt = {'Delimiter',','};
fmt = repmat('%f',1,4);
NC = [];
fid = fopen(format_path,'rt'); % this is format setting .inp file, do not change
flag=0;
while ~feof(fid)
    str = fgetl(fid);
    if strncmp('*Node',str,5)
        while ~feof(fid)
            str = fgetl(fid);
            if strncmp('*Element',str,5)
                flag=1;
                break
            end
            vec = str2num(str);
            if vec(4) ~= 0
                NC = [NC;vec];
            end
        end
    end
    if flag==1
        break
    end
end
fclose(fid);

%% Map Measured Data to Node Coords
% Fit gaussian for outside field of view
[X,Y] = meshgrid([-ImpSize(1)/2,-ImSize(1)*SPACING_mm_pix(1)/2:SPACING_mm_pix(1):ImSize(1)*SPACING_mm_pix(1)/2-SPACING_mm_pix(1),ImpSize(1)/2], ...
                    [-ImpSize(2)/2,-ImSize(2)*SPACING_mm_pix(2)/2:SPACING_mm_pix(2):ImSize(2)*SPACING_mm_pix(2)/2-SPACING_mm_pix(2),ImpSize(2)/2]);

minLp = min(Lp,[],"all");
maxLp = max(Lp,[],"all");
minV = maxLp-1.0; % 1.0 is best guess of half indentation depth, change estimate with your use, but this doesn't strongly affect result
V = [minV*ones(1,size(Lp,2));Lp;minV*ones(1,size(Lp,2))];
V = [minV*ones(size(V,1),1),V,minV*ones(size(V,1),1)];

[Xq,Yq] = meshgrid(-ImpSize(1)/2:ImpElementSize:ImpSize(1)/2, ...
                    -ImpSize(2)/2:ImpElementSize:ImpSize(2)/2);
Vq = interp2(X,Y,V,Xq,Yq,'spline'); %,min(V,[],"all"));

fX = reshape(X,[],1);
fY = reshape(Y,[],1);
fV = reshape(V,[],1);

fo = fitoptions('Method','NonlinearLeastSquares',...
               'Lower',[0,-1,10,-1,minV*0.9],...
               'Upper',[Inf,1,Inf,1,minV*1.1],...
               'StartPoint',[0.15,0,10,0,minV]);

ft = fittype( 'a*exp(-((x-b)*(x-b))/(2*c*c)-((y-d)*(y-d))/(2*c*c))+f', ...
        'independent', {'x', 'y'}, 'dependent', {'z'},'coefficients',{'a','b','c','d','f'},'options',fo ); 

f = fit([fX, fY],fV,ft);
%figure
%plot(f,[fX, fY],fV)
Vf = f(Xq,Yq);

% then set border around ROI to nans and use inpaint_nans
t = (-ImSize(1)*SPACING_mm_pix(1)/2 < Xq)&(Xq < ImSize(1)*SPACING_mm_pix(1)/2-SPACING_mm_pix(1))& ...
    (-ImSize(2)*SPACING_mm_pix(2)/2 < Yq)&(Yq < ImSize(2)*SPACING_mm_pix(2)/2-SPACING_mm_pix(2));
Vf(t) = Vq(t); % put real data in FOV
border = 20*ImpElementSize;
t = (-ImSize(1)*SPACING_mm_pix(1)/2-border < Xq)&(Xq < ImSize(1)*SPACING_mm_pix(1)/2-SPACING_mm_pix(1)+border)& ...
    (-ImSize(2)*SPACING_mm_pix(2)/2-border < Yq)&(Yq < ImSize(2)*SPACING_mm_pix(2)/2-SPACING_mm_pix(2)+border)&~t;
Vf(t) = NaN;

Vf = inpaint_nans(Vf,3); % inpaint smooth connection between real data and fit
%% Check fit, extrapolation and smoothness
%figure
%plot(f,[fX, fY],fV)
%ax = gca; % Get current axes
%ax.ZDir = 'reverse'; % Flip Z-axis direction
figure
%scatter3(X,Y,-V,1,"blue")
%hold on
surf(Xq,Yq,Vf) %L0-Vf)
axis equal;
xlim([-5, 5]); % Set x-axis limits
ylim([-5, 5]); % Set y-axis limits
zlim([0, 5.5]); % Set z-axis limits
%hold off
%title('Fit and replace method');
% gradients
%createfigure(-Lp)
%createfigure(-Vf)
%[Gmag,~] = imgradient(-Vf,"prewitt");
%[Gmag2,~] = imgradient(Gmag,"prewitt");
%createfigure(Gmag)
%createfigure(Gmag2)

%% Writing Boundary Conditions to .inp file
Xq_rnd = round(Xq(:), 1);
Yq_rnd = round(Yq(:), 1);
NC_rnd = round(NC(:,2:3), 1);

if all(Xq_rnd == NC_rnd(:,1)) && all(Yq_rnd == NC_rnd(:,2))
    BCs = reshape(L0 - Vf, [], 1);
    
    if isfile(inp_path)
        error('Error, new .inp file already exists');
    end
    
    % Read entire file into memory
    lines = readlines(format_path);
    
    % Find indices for boundary conditions
    bc_start_idx = find(lines == "** Name: IMPTOP-COMPRESS Type: Displacement/Rotation", 1);
    % bc_end_idx = find(lines == "** INTERACTIONS", 1);
    bc_end_idx = find(startsWith(lines, "IMP-1.IMPTOPSET, 3, 3,"), 1) + 1; % to allow it to find ALE conditions

    if isempty(bc_start_idx) || isempty(bc_end_idx)
        error('Error: Boundary conditions section not found in format file.');
    end

    % Open file for writing
    fid_inp = fopen(inp_path, 'w');
    
    % Write header up to boundary conditions
    fprintf(fid_inp, '%s\n', lines(1:bc_start_idx));

    % Write new boundary conditions
    fprintf(fid_inp, '** Name: ImpBC Type: Displacement/Rotation\n');
    fprintf(fid_inp, '*Boundary, amplitude=SMOOTH\n');
    fprintf(fid_inp, 'IMP-1.%d, 3, 3, %12g\n', [NC(:,1)'; BCs']);

    % Write remaining lines
    fprintf(fid_inp, '%s\n', lines(bc_end_idx:end));

    % Close file
    fclose(fid_inp);
else
    error('Error, BC and node coordinates do not match');
end

%% Submit Job
% create .py file
delete(['F:\\Rhys\\MATLAB Workspace' '\\submit_var.py']);
fid = fopen(['F:\\Rhys\\MATLAB Workspace' '\\submit_var.py'], 'w');
    fprintf(fid,'outDir = ''%s''\n','F:\\Rhys\AbaqusModels\\Comp_SOP_2\\');
    fprintf(fid,'inpPath = ''%s''\n',inp_path);
    fprintf(fid,'dataName = ''%s''\n',inp_name);
    fprintf(fid,'RAM = %d\n',10); % max ram use in GB
fclose(fid);

% run
cd('F:\\Rhys\\MATLAB Workspace') %\\Comp_SOP')
system(['abaqus cae ','noGUI','=submit.py',' &']); % EDIT 'submit.py' FILE DIRECTLY TO CHANGE DOMAINS-CPUs
delete('abaqus.rpy*'); % clean up after abaqus
cd(work_path)

disp('wait for completion')

%% Read Data
%inp_name = 'im1_inc_Up5_5mm_C'; % file name for new .inp file
out_path = ['F:\\Rhys\AbaqusModels\\Comp_SOP_2\\',inp_name,'.odb'];

% create variable .py file
delete(['F:\\Rhys\\MATLAB Workspace' '\\read_var.py']);
fid = fopen(['F:\\Rhys\\MATLAB Workspace' '\\read_var.py'], 'w');
    fprintf(fid,'out_path = ''%s''\n',out_path);
    fprintf(fid,'work_path = ''%s''\n',work_path);
fclose(fid);

% run noGUI cae to get results by defining path along FOV
cd('F:\\Rhys\\MATLAB Workspace')
system(['abaqus cae ','noGUI','=read_CompSOP.py',' &']);
delete('abaqus.rpy*'); % clean up after abaqus

%% Visualise (load relevant config file first)

load('LBCO1.mat')
load('LBCO2.mat')
load('LBCO3.mat')
load('LBS3.mat')

% load relevant config file
ImSize = [config.ImSize(2),config.ImSize(1)]; % changed to [X,Y]
FOV_mm = [config.FOV_mm(2),config.FOV_mm(1)];
SPACING_mm_pix = [config.SPACING_mm_pix(2),config.SPACING_mm_pix(1)];

% Average over duplicate coordinates in stress at surface (discontinuity in stress)
% Extract indices and values
idx = S3(:,1);
val = S3(:,2);
% Find unique indices
[unique_idx, ~, ic] = unique(idx);
% Preallocate result
avg_vals = accumarray(ic, val, [], @mean);
% Recombine
nS3 = [unique_idx, avg_vals];

% interpolate to grid over FOV
[mX,mY] = meshgrid(-ImSize(1)*SPACING_mm_pix(1)/2:SPACING_mm_pix(1):ImSize(1)*SPACING_mm_pix(1)/2-SPACING_mm_pix(1), ...
                    -ImSize(2)*SPACING_mm_pix(2)/2:SPACING_mm_pix(2):ImSize(2)*SPACING_mm_pix(2)/2-SPACING_mm_pix(2));

% sparse version for 3D visualisation
%[mX,mY] = meshgrid(-ImSize(1)*SPACING_mm_pix(1)/2:10*SPACING_mm_pix(1):ImSize(1)*SPACING_mm_pix(1)/2-SPACING_mm_pix(1), ...
%                    -ImSize(2)*SPACING_mm_pix(2)/2:10*SPACING_mm_pix(2):ImSize(2)*SPACING_mm_pix(2)/2-SPACING_mm_pix(2));

mS3 = griddata(CO1(:,2),CO2(:,2),nS3(:,2),mX,mY);

figure();
surf(mX,mY,-mS3)
%% Same but for strains
% Average over duplicate coordinates at surface (discontinuity)
% Extract indices and values
load('LBNE3.mat')
idx = NE3(:,1);
val = NE3(:,2);
% Find unique indices
[unique_idx, ~, ic] = unique(idx);
% Preallocate result
avg_vals = accumarray(ic, val, [], @mean);
% Recombine
nNE3 = [unique_idx, avg_vals];

mNE3 = griddata(CO1(:,2),CO2(:,2),nNE3(:,2),mX,mY);

load('LBLE3.mat')
idx = LE3(:,1);
val = LE3(:,2);
% Find unique indices
[unique_idx, ~, ic] = unique(idx);
% Preallocate result
avg_vals = accumarray(ic, val, [], @mean);
% Recombine
nLE3 = [unique_idx, avg_vals];

mLE3 = griddata(CO1(:,2),CO2(:,2),nLE3(:,2),mX,mY);

%% Visualise
createfigure(-mS3*1000)


%%
CS = -mS3*1000;
save(['F:\Rhys\MATLAB Workspace\CompStressResults\',inp_name,'_CompStress.mat'],'CS')
createfigure(CS)

%% Visualise previously saved
inp_name = 'im1_inc_Up5_5mm_C';
load(['F:\Rhys\MATLAB Workspace\CompStressResults\',inp_name,'_CompStress.mat'])
createfigure(CS)
%% Visualise algrebraic
inp_name = 'im1_M10_Up5_5mm_C';
load(['F:\Rhys\MATLAB Workspace\CompStressResults\',inp_name,'_AlgStress.mat'])
createfigure(stress_map)

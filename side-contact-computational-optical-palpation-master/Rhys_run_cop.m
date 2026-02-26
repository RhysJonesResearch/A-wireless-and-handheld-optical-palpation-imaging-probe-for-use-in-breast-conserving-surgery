%% Example script for computational optical palpation
% Add to pathLpe
% addpath(genpath('../computational-optical-palpation/'));

%% Load .mat file for desired SOP Probe image
%% Run Init_Config for desired SOP Probe image
%% User Input
% Meta data
meta.job = 'Test_CSOP_28_ES4_f0p02_m0p1';
meta.model = 'Model-1';
meta.gen = 'computational QOCE toolbox';
meta.output_path =  'F:\Rhys\COP_Outputs';
meta.abaqus_work_dir = 'F:\Rhys\AbaqusModels\COP_Workspace';
% Thickness data
L0 = config.LayerThickness;
LT = L_ToCOP;
% Material
% UNCOMMENT BELOW FOR HYPERELASTIC, COMMENT OUT BELOW THAT
% clear material
% material.C10 = 0.002402;  % 0.0022;
% material.C01 = 4.1371e-04; % 7.03E-4;
% material.Den = 0.01; 
% IF WANT LINEAR ELASTIC COMMENT OUT ABOVE, UNCOMMENT BELOW
clear material
material.E = 11568.0; % Best estimate of Elasticity from True Stress / True Strain
material.v = 0.48; % keep less than 0.485 unless change element type
material.Den = 0.005; % need to fix rf to layer density ratio to reflect mesh size ratio
% Meshing
opt.size = [config.FOV_mm(1)+config.padpixels*config.SPACING_mm_pix(1),config.FOV_mm(2)+config.padpixels*config.SPACING_mm_pix(2)]; % FOV (mm)
opt.padpixels_mm = (config.padpixels*config.SPACING_mm_pix(1));
opt.finalPix = [config.ImSize(1),config.ImSize(2)];
opt.mesh.mesh_type = 'hex'; %{hex,tet,'tet10'}
opt.mesh.elem_type = 'C3D8';
opt.mesh.mesh_size = 0.1; % 0.5,0.25,0.1,0.05 % specifies mesh size, isotropic if length=1, in [x,y,z] if length=3;
% Friction
opt.frict.plate = 0.02; %friction coefficient of layer with plate, set to 0.01 if not written on job name
opt.frict.sample = 0.001; %friction coefficient of layer with sample (should be small as sample is supposed to expand with layer)
% Interaction Properties, 1.0 makes the surface in question the master surface with respect to the layer
opt.int.weight.plate = 1.0; %0.9, 0.5
opt.int.weight.sample = 1.0; % 0.75, 0.5

%% Run COP
save([meta.output_path,'\','inputs_',meta.job,'.mat'],'meta','L0','LT','material','opt');
[M] = main_cop_explicit_uft8( meta, L0, LT, material, opt ); % Only have one in path

%% Read COP
meta.output_path =  'F:\Rhys\COP_Outputs';
meta.job = '231104_Inc_5_5mm3_10p_highres_sig7';
load([meta.output_path,'\','inputs_',meta.job,'.mat'],'meta','L0','LT','material','opt');
[T] = read_cop_explicit( meta, L0, LT, material, opt );
%%
T = -T/1000;
%% Visualise Results
createfigure(T)
loc = [meta.output_path,'\',meta.job];
mkdir(loc);
save([loc,'\','COP_T.mat'],'T');

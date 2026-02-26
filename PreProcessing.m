%% Steps
% Config
% Preprocessing and artifact removal
% Transition detection
% Gridfit for smooth continuous image
% add border taper to flat


%% Import SOP disparity map
% right click and load data
% data should be saved as "image" of 2D MATLAB array of disparity values

config.ImSize = size(image);
LT = 5.0; % layer thickness
config.LayerThickness = LT;
config.FOV_mm = [10.0,8.0]; % WE EDIT THESE VALUES LATER AFTER THE AVERAGE OF THE DIST_MAP HAS BEEN FOUND
config.SPACING_mm_pix = config.FOV_mm./config.ImSize; % AND THESE
config.padpixels = 100;

padpixels = config.padpixels;
y_max = config.ImSize(1);
x_max = config.ImSize(2);

%% Pre-processing
m1 = min(min(image));
m2 = max(max(image));
createfigure2(image,m1,m2)
image = medfilt2(image,[5,5],"symmetric");
image = imgaussfilt(image, 3);
createfigure2(image,m1,m2)

%% gradients
createfigure(image)
[Gmag,~] = imgradient(image,"prewitt");
[Gmag2,~] = imgradient(Gmag,"prewitt");
createfigure(Gmag)
createfigure(Gmag2)

%% Visualise 3D
figure();
surf(image,'EdgeColor', 'none')

%% Disparity to Distance Mapping
% Load m,c,mcROI,mcWindow,im1_ROI,Window,1D_disp_model
% these are calibration data defining the relationship between disparity
% and distance from the imaging window
mcROI    = double(mcROI);
im1_ROI  = double(im1_ROI);
window   = double(window);
mcWindow = double(mcWindow);
disp_map = image;
try
    size(m);
    size(c);
    try
        disp('mcROI: ')
        disp(mcROI)
        disp('mcWindow: ')
        disp(mcWindow)
        mcROI_flag = 1; % 0 means TURNED OFF
        noTranslate = 0; % 1 means not considering ROI translation
    catch ME
        disp('Error: No indicator of ROI for 2D disparity to displacment map');
        disp(['Error: ', ME.message]);
        mcROI_flag = 0;
    end
    if isequal(size(m), size(disp_map))
        dist_map = m .* disp_map + c;
    elseif (size(m,1) > size(disp_map,1)) && (size(m,2) > size(disp_map,2)) && (mcROI_flag == 1)
        disp('Warning: Interpolating 2D disparity to displacement map');
        yy = linspace(mcROI(1), mcROI(2)-mcWindow-1, mcROI(2)-mcROI(1)-mcWindow);
        xx = linspace(mcROI(3), mcROI(4)-mcWindow-1, mcROI(4)-mcROI(3)-mcWindow);
        [X, Y] = meshgrid(xx, yy);
        points = [X(:), Y(:)];
        m_points = m(:);
        c_points = c(:);
        
        yy = linspace(im1_ROI(1), im1_ROI(2)-window-1, im1_ROI(2)-im1_ROI(1)-window);
        xx = linspace(im1_ROI(3), im1_ROI(4)-window-1, im1_ROI(4)-im1_ROI(3)-window);
        [X, Y] = meshgrid(xx, yy);
        
        m_new = griddata(points(:,1), points(:,2), m_points, X, Y, 'linear');
        c_new = griddata(points(:,1), points(:,2), c_points, X, Y, 'linear');
        
        dist_map = m_new .* disp_map + c_new;
    elseif ((size(m,1) < size(disp_map,1)) || (size(m,2) < size(disp_map,2))) && (mcROI_flag == 1) && (noTranslate == 0)
        disp('Error: Extrapolating 2D disparity to displacement map using nearest value method');
        yy = linspace(mcROI(1), mcROI(2)-mcWindow-1, mcROI(2)-mcROI(1)-mcWindow);
        xx = linspace(mcROI(3), mcROI(4)-mcWindow-1, mcROI(4)-mcROI(3)-mcWindow);
        [X, Y] = meshgrid(xx, yy);
        points = [X(:), Y(:)];
        m_points = m(:);
        c_points = c(:);
        
        yy = linspace(im1_ROI(1), im1_ROI(2)-window-1, im1_ROI(2)-im1_ROI(1)-window);
        xx = linspace(im1_ROI(3), im1_ROI(4)-window-1, im1_ROI(4)-im1_ROI(3)-window);
        [X, Y] = meshgrid(xx, yy);
        
        m_new = griddata(points(:,1), points(:,2), m_points, X, Y, 'nearest');
        c_new = griddata(points(:,1), points(:,2), c_points, X, Y, 'nearest');
        
        dist_map = m_new .* disp_map + c_new;
    elseif ((size(m,1) < size(disp_map,1)) || (size(m,2) < size(disp_map,2))) && (mcROI_flag == 1) && (noTranslate == 1)
        disp('Error: Extrapolating 2D disparity to displacement map using nearest value method');
        yy = linspace(mcROI(1)-mcROI(1), mcROI(2)-mcWindow-1-mcROI(1), mcROI(2)-mcROI(1)-mcWindow);
        xx = linspace(mcROI(3)-mcROI(3), mcROI(4)-mcWindow-1-mcROI(3), mcROI(4)-mcROI(3)-mcWindow);
        [X, Y] = meshgrid(xx, yy);
        points = [X(:), Y(:)];
        m_points = m(:);
        c_points = c(:);

        yy = linspace(im1_ROI(1)-im1_ROI(1), im1_ROI(2)-window-1-im1_ROI(1), im1_ROI(2)-im1_ROI(1)-window);
        xx = linspace(im1_ROI(3)-im1_ROI(3), im1_ROI(4)-window-1-im1_ROI(3), im1_ROI(4)-im1_ROI(3)-window);
        [X, Y] = meshgrid(xx, yy);
        
        m_new = griddata(points(:,1), points(:,2), m_points, X, Y, 'nearest');
        c_new = griddata(points(:,1), points(:,2), c_points, X, Y, 'nearest');
        
        dist_map = m_new .* disp_map + c_new;
    else
        disp('Error: Using 1D disparity to displacement');
        dist_map = disp_model_1D(1) * disp_map + disp_model_1D(2);
    end
catch ME
    disp('Error: Using 1D disparity to displacement');
    disp(['Error: ', ME.message]);
    fprintf('Occurred in: %s (Line %d)\n', ME.stack(1).file, ME.stack(1).line);
    dist_map = disp_model_1D(1) * disp_map + disp_model_1D(2);
end

%% Visualise
createfigure(disp_map)
createfigure(-dist_map)

%% gradients
createfigure(dist_map)
[Gmag,~] = imgradient(dist_map,"prewitt");
[Gmag2,~] = imgradient(Gmag,"prewitt");
createfigure(Gmag)
createfigure(Gmag2)

%% Visualise 3D
figure();
surf(dist_map,'EdgeColor', 'none')

%% Strain
strain_map = -(LT - dist_map)/LT;
createfigure(strain_map)

%% Stress 5, Eng-Eng from Neo-Hooke, convert to true
% data is from uniaxial testing on layer material, then fit to NeoHooke
% model
e_strain = [-0.98, -0.955, -0.93, -0.905, -0.88, -0.855, -0.83, -0.805, -0.78, -0.755, -0.73, -0.705, -0.68, -0.655, -0.63, -0.605, -0.58, -0.555, -0.53, -0.505, -0.48, -0.455, -0.43, -0.405, -0.38, -0.355, -0.33, -0.305, -0.28, -0.255, -0.23, -0.205, -0.18, -0.155, -0.13, -0.105, -0.08, -0.055, -0.03, -0.005, 0.02];
e_stress = 1000*[-11.8899, -2.34843, -0.970279, -0.526529, -0.329707, -0.225517, -0.163759, -0.124148, -0.0972181, -0.0780684, -0.0639559, -0.0532479, -0.0449234, -0.0383172, -0.032981, -0.0286037, -0.0249639, -0.0219007, -0.0192948, -0.017056, -0.0151156, -0.0134201, -0.0119274, -0.0106043, -0.00942381, -0.00836438, -0.00740827, -0.00654086, -0.00575006, -0.00502576, -0.00435947, -0.003744, -0.00317325, -0.00264201, -0.0021458, -0.00168077, -0.00124357, -0.000831299, -0.000441415, -7.16991E-05, 0.000279801];
t_strain = log(1+e_strain);
t_stress = e_stress.*(1+e_strain);
%figure();
%plot(e_strain,e_stress)
%hold on
%plot(e_strain,t_stress)
% then get strain map, for each location find correct and corresponding true stress
true_stress_map_5 = interp1(e_strain, t_stress, strain_map, 'spline', 'extrap');
createfigure(-true_stress_map_5)
%%
createfigure(-true_stress_map_5)
%% FOV is affected by distance to the sample after compression, data is from calibration with target of 1mm squares
config.SPACING_mm_pix = [0.001009*abs(mean2(dist_map))+0.020954,0.001009*abs(mean2(dist_map))+0.020954];
config.FOV_mm = config.SPACING_mm_pix .* config.ImSize;

%% save input file and algebraic stress results
inp_name = 'test_1';
save(['C:\MATLAB Workspace\CompStressResults\',inp_name,'_config.mat'],'config')
save(['C:\MATLAB Workspace\CompStressResults\',inp_name,'_Strain.mat'],'strain_map')
save(['C:\MATLAB Workspace\CompStressResults\',inp_name,'_AlgStress.mat'],'stress_map')
save(['C:\MATLAB Workspace\CompStressResults\',inp_name,'_TruAlgStress.mat'],'true_stress_map_5')


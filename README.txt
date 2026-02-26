To run model:
1. combine model_part_1 and model_part_2 in any text editor
2. Export your stereoscopic optical palpation raw data as a 2D MATLAB array of disparity values
3. Run through the sections of PreProcessing.m
4. Run through the sections of Set_CompSOP_BCs.m
5. View results

You will need to characterise the relationship between disparity and distance for your own device. In this repository m and c represent the gradient and y intercept of linear fits in y = m*x+c, where y is the distance from the imaging window, and x is the disparity.
mcWindow and mcROI are the window size and region of interest in the disparity mapping algorithm prior to processing.

You will need ABAQUS and MATLAB licenses, and an installation of Python.

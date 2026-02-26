from abaqus import *
from abaqusConstants import *
import section
import regionToolset
import displayGroupMdbToolset as dgm
import part
import material
import assembly
import step
import interaction
import load
import mesh
import optimization
import job
import sketch
import visualization
import xyPlot
import displayGroupOdbToolset as dgo
import connectorBehavior
import numpy
from scipy.io import savemat
import itertools
import os, time
import threading
import signal
from abaqus import getWarningReply, YES, NO

# Load MATLAB assigned variables
execfile('read_var.py')

try:
    o3 = session.openOdb(name=out_path)
    session.viewports[session.currentViewportName].setValues(displayedObject=o3)
    session.viewports[session.currentViewportName].makeCurrent()
    session.mdbData.summary()
    odb = session.odbs[out_path]
except:
    print('Database output processing failed')

step = odb.steps['Compress']
num_frames = len(step.frames)
session.viewports[session.currentViewportName].odbDisplay.setFrame(step=0, frame=num_frames) # set last frame


NODES=odb.rootAssembly.instances['LAYER-1'].nodeSets['LAYERFOV'].nodes
NODE_LABELS=[]
for i in range(len(NODES)):
    NODE_LABELS.append(odb.rootAssembly.instances['LAYER-1'].nodeSets['LAYERFOV'].nodes[i].label)
session.Path(name='Path-1', type=NODE_LIST, expression=(('LAYER-1', NODE_LABELS), ))
# LBCO1
session.viewports[session.currentViewportName].odbDisplay.setPrimaryVariable(
    variableLabel='COORD', outputPosition=NODAL, refinement=(COMPONENT, 'COOR1'))
pth = session.paths['Path-1']
xy1 = xyPlot.XYDataFromPath(path=pth, includeIntersections=False, 
    projectOntoMesh=False, pathStyle=PATH_POINTS, numIntervals=10, 
    projectionTolerance=0, shape=DEFORMED, labelType=SEQ_ID, 
    removeDuplicateXYPairs=True, includeAllElements=False)
mdic = {"CO1": numpy.asarray(xy1), "label": "FOV_Nodes"}
savemat(work_path+'LBCO1'+'.mat', mdic)
# LBCO2
session.viewports[session.currentViewportName].odbDisplay.setPrimaryVariable(
    variableLabel='COORD', outputPosition=NODAL, refinement=(COMPONENT, 'COOR2'))
pth = session.paths['Path-1']
xy1 = xyPlot.XYDataFromPath(path=pth, includeIntersections=False, 
    projectOntoMesh=False, pathStyle=PATH_POINTS, numIntervals=10, 
    projectionTolerance=0, shape=DEFORMED, labelType=SEQ_ID, 
    removeDuplicateXYPairs=True, includeAllElements=False)
mdic = {"CO2": numpy.asarray(xy1), "label": "FOV_Nodes"}
savemat(work_path+'LBCO2'+'.mat', mdic)
# LBCO3
session.viewports[session.currentViewportName].odbDisplay.setPrimaryVariable(
    variableLabel='COORD', outputPosition=NODAL, refinement=(COMPONENT, 'COOR3'))
pth = session.paths['Path-1']
xy1 = xyPlot.XYDataFromPath(path=pth, includeIntersections=False, 
    projectOntoMesh=False, pathStyle=PATH_POINTS, numIntervals=10, 
    projectionTolerance=0, shape=DEFORMED, labelType=SEQ_ID, 
    removeDuplicateXYPairs=True, includeAllElements=False)
mdic = {"CO3": numpy.asarray(xy1), "label": "FOV_Nodes"}
savemat(work_path+'LBCO3'+'.mat', mdic)
# LBS3
session.viewports[session.currentViewportName].odbDisplay.setPrimaryVariable(
    variableLabel='S', outputPosition=INTEGRATION_POINT, refinement=(COMPONENT, 'S33'))
pth = session.paths['Path-1']
xy1 = xyPlot.XYDataFromPath(path=pth, includeIntersections=False, 
    projectOntoMesh=False, pathStyle=PATH_POINTS, numIntervals=10, 
    projectionTolerance=0, shape=DEFORMED, labelType=SEQ_ID, 
    removeDuplicateXYPairs=True, includeAllElements=False)
mdic = {"S3": numpy.asarray(xy1), "label": "FOV_Nodes"}
savemat(work_path+'LBS3'+'.mat', mdic)
# LBNE3
session.viewports[session.currentViewportName].odbDisplay.setPrimaryVariable(
    variableLabel='NE', outputPosition=INTEGRATION_POINT, refinement=(COMPONENT, 'NE33'))
pth = session.paths['Path-1']
xy1 = xyPlot.XYDataFromPath(path=pth, includeIntersections=False, 
    projectOntoMesh=False, pathStyle=PATH_POINTS, numIntervals=10, 
    projectionTolerance=0, shape=DEFORMED, labelType=SEQ_ID, 
    removeDuplicateXYPairs=True, includeAllElements=False)
mdic = {"NE3": numpy.asarray(xy1), "label": "FOV_Nodes"}
savemat(work_path+'LBNE3'+'.mat', mdic)
# LBLE3
session.viewports[session.currentViewportName].odbDisplay.setPrimaryVariable(
    variableLabel='LE', outputPosition=INTEGRATION_POINT, refinement=(COMPONENT, 'LE33'))
pth = session.paths['Path-1']
xy1 = xyPlot.XYDataFromPath(path=pth, includeIntersections=False, 
    projectOntoMesh=False, pathStyle=PATH_POINTS, numIntervals=10, 
    projectionTolerance=0, shape=DEFORMED, labelType=SEQ_ID, 
    removeDuplicateXYPairs=True, includeAllElements=False)
mdic = {"LE3": numpy.asarray(xy1), "label": "FOV_Nodes"}
savemat(work_path+'LBLE3'+'.mat', mdic)

odb.close()
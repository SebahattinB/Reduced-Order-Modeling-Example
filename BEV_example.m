%% Reduced Order Modeling of Battery Electric Vehicle Thermal Management System
% This example shows how to create an AI-based surrogate model (static reduced order model (ROM)) 
% of an electric vehicle thermal management system. This example requires
% Simscape(TM) Battery(TM), Simscape Electrical(TM), Simscape Driveline(TM), Simscape
% Fluids(TM), and Stateflow(R) software. 
%
% <<electricvehicle.png>>
%
% The example uses the Reduced Order Modeler app to:
%
% * Design experiments
% * Generate input and output data from the virtual vehicle model
% * Train an AI-based surrogate model from the collected data using preconfigured training templates
%
% You can then use the trained surrogate model for:
%
% * Iterative optimization to identify optimal designs for different design scenarios, changing requirements, 
% and competing criteria
% * Performing rapid trade-off and "what if" studies
%%
%% Virtual Vehicle Model
%
%%
% Open the Simulink(R) model and update the diagram by pressing the keys
% *Ctrl+D*. Doing so evaluates the model block parameter expressions, 
% determines their values, and gets the Simulink model ready for
% simulation.
open_system("BEV_Thermal_Management")
%%
% The virtual vehicle model used in this example is a Simscape(TM) model of a mid-size battery electric vehicle (BEV) 
% that includes the vehicle powertrain, driveline, thermal management, and all the required interdependencies. To 
% analyze the overall energy consumption, the model is set up to simulate the vehicle for 700 kms over a drive-and-charge 
% scenario. This holistic vehicle consumption model provides a way to perform analysis and virtual testing on 
% the entire vehicle for different scenarios. For more information on how to model a thermal management system of a battery 
% electric vehicle, refer to <https://www.mathworks.com/help/hydro/ug/sscfluids_ev_thermal_management.html Electric Vehicle Thermal Management> 
% example from Simscape Fluids.
%
% To optimize the thermal management system design to minimize the overall energy consumption, you can directly leverage the 
% virtual vehicle model with Simscape. However, for performing iterative optimizations due to changing design requirements or 
% for different scenarios, creating an AI-based surrogate model (static ROM) can be valuable. It can additionally aid in performing rapid 
% trade-off and "what if" studies.
%
% A static ROM is a time independent function that maps input values to output values. In this example, the input values are the design 
% parameters of interest in our electric vehicle and the output value is the total energy consumed by the vehicle. Creating an AI-based ROM 
% incurs a one-time cost of collecting data from the virtual vehicle model and using that data to train an AI model. But with significant speed 
% up in the inference time, the value of the static ROM becomes more apparent for iterative optimizations, with each optimization often requiring 
% many simulation evaluations.
%
% The workflow highlighted in this example is applicable to any third-party finite element analysis (FEA) or computational fluid dynamics (CFD) 
% model that often runs too slow for design analysis or design optimization problems, where the detailed model needs to be evaluated thousands of times.
%
%% Configure ROM Inputs and Outputs
% The Reduced Order Modeler app lets you specify the inputs and outputs of the desired ROM, specify the design experiments to simulate the 
% Simulink model, collect data, and use the collected data to train the ROM.
%
% The first step in the workflow is to specify the inputs and outputs of the ROM. To start this process, open the Reduced Order Modeler app.
%%
reducedOrderModeler("BEV_Thermal_Management")
%%
% 
% In the app, on the *Reduced Order Model* tab, click *New Session*. Doing
% so opens the Select ROM I/Os dialog box. In the Select ROM I/Os dialog
% box, click *Select Parameters* and select:
% 
% * |blower_Ki| and |blower_Kp| from the block |BEV_Thermal_Management/Controls/Cabin Air Control/PID Controller|
% * |compressor_Ki| and |compressor_Kp| from the block
% |BEV_Thermal_Management/Controls/Compressor Control/PID Controller|
% * |heater_max_power| from the block |BEV_Thermal_Management/Heater/Max
% Power [W]|
% * |ptc_max_power| from the block |BEV_Thermal_Management/PTC/Max Power [W]|
% * |vehSpeedMax| from the block |BEV_Thermal_Management/Scenario/Drive Cycle Logic| 
%  
% To select a parameter, click the corresponding block in the model and
% then select it in the drop-down list. You can see that all the parameters
% have the I/O type |ROM & Simulation Input|. This allows you to collect data for different combinations of parameter values representing different conditions.
%
% To capture the energy consumed by the electric vehicle, |consDriving|, as the output, you use a post processing function, |calcEnergyConsumption|, that accesses 
% the simulation logs after each simulation run and computes the energy consumption. Now, in the Select ROM I/Os dialog box, click *Select Signals* and select 
% |VehDst| signal from |BEV_Thermal_Management/Scenario|. Change the *I/O Type* of this signal to |ROM Output|. Select the *Transform ROM output signal* checkbox 
% and select *Use function to transform*. Click *Browse* and select the |calcEnergyConsumption| function as the function to use. 
%
% <<SelectROMIO.png>>
%
% In the *Transform Output Signal* dialog box, click *OK*.
%
% <<SelectROMIO_validate.png>>
%
% In the Select ROM I/Os dialog box, click *OK*.
%% Specify Experiments and Collect Data from the Virtual Vehicle
% The next step is to create experiments and collect data from the virtual vehicle. To specify 
% how to vary the parameters, in the app, on the *Reduced Order Model* tab, click *New Experiment*.
%
% To configure the experiment settings for the |blower_Ki|, |blower_Kp|, |compressor_Ki|, |compressor_Kp|, |heater_max_power|, |ptc_max_power|, and |vehSpeedMax| 
% parameters, in the *Configure Experiment* pane, set the *Method* to |Distribution| and then click *Edit Distributions*. 
% In the Edit Distributions dialog box, in the *Sampling Method* drop-down list, select |Latin Hypercube|. Use uniform distribution for all parameters. 
% Enter the lower and upper limits for each parameter based on ranges from baseline simulation and engineering judgement:
% 
% * |blower_Ki| range — 0.006 to 0.007
% * |blower_Kp| range — 0.037 to 0.05
% * |compressor_Ki| range — 0.2 to 0.4
% * |compressor_Kp| range — 0.9 to 1.1
% * |heater_max_power| range — 5000 to 7000
% * |ptc_max_power| range — 2000 to 3000
% * |vehSpeedMax| range — 110 to 140
%
% <<EditDistributions.png>>
%
% Click *OK*. In the *Configure Experiment* pane, set the *Number of samples* to 100 and click *Apply*. The overall experiment definition now produces 100 simulation runs, 
% one for each combination of parameter values.
%
% <<ExpSetupSession.png>>
%
% To skip to this step in the example, on the *Reduced Order Model* tab, click *Open Session* and select the 
% |BEV_Thermal_Management_ROMSession_expsetup.mat| session file. The example session files are located in the add-on example folder that you can find by typing 
% |which BEV_Thermal_Management_ROMSession_expsetup.mat| in the MATLAB® command window.
%
% The next step is to collect data by running simulations. If you have Parallel Computing Toolbox™, you can run these simulations in parallel by clicking *Simulation Options* 
% on the *Reduced Order Modeler* tab and selecting *Use parallel when running multiple simulations* in the Run Options dialog box.
%
% On the *Reduced Order Modeler* tab, click *Run Simulations*. As running 100 simulations takes time, to skip the simulations, open the |BEV_Thermal_Management_ROMSession_results.mat| 
% session file which contains the pre-collected data from the virtual
% vehicle. After opening the session file, on the *Reduced Order Model*
% tab, click *Open Results*.
%
% <<CollectedDataSession.png>>
%
% After data collection, the supported training models are visible in the *Create Model* section on the *Reduced Order Model* tab.
%
%% Create a Static Reduced Order Model Using an MLP Network
% Create a multi-layer perceptron (MLP) network to map the dependency from the parameters |blower_Ki|, |blower_Kp|, |compressor_Ki|, |compressor_Kp|, |heater_max_power|, |ptc_max_power|, 
% and |vehSpeedMax| to the total energy consumed by the vehicle, |consDriving|.
%
% On the *Reduced Order Model* tab, in the *Create Model* section, click *MLP Network*. In the Export Results dialog box, select the experiment results to export and click *OK*. 
% Doing so launches the Experiment Manager app. In the Create Experiment dialog box, select *New Project*, click *OK*, and choose a suitable name and folder location. Experiment 
% Manager creates an experiment to train an MLP network using the collected data. Experiment Manager sweeps over different hyperparameters to train different models and finds the 
% models that work best. For training, use the default hyperparameters and their values. That is, set
%
% * |HiddenLayerSize| to [16 32] – The number of hidden units in the sigmoid layer
% * |NumberLayers| to [1 2] - The number of layers in the MLP
%
% Use the default training function, |Experiment1_training1|. You can also edit this function, if needed. To do so, in the *Training Function* section, click *Edit*. 
%
% Now to train different models, on the *Experiment Manager* tab, click *Run*. To train models in parallel, on the *Experiment Manager* tab, in the *Execution* section, set *Mode* 
% to |Simultaneous|, and then click *Run*.
%
% The experiment results table shows each trained model as a row. The value of the hyperparameters for each model are shown along with the model performance metrics.
%
% * *TrainingLoss* is the mean-squared error of the trained model, computed using outputs from simulations of the original training data values. The training data values were used to train the model.
% * *TestMSE* is the mean-squared error of the trained model, computed using outputs from simulations for the original test data values. The test data values were not used to train the model.
%
% Sort the trained models by *TestMSE* in ascending order by clicking the *TestMSE* column header.
%
% <<ExperimentManagerResults.png>>
%
% Models with low *TestMSE* and low *TrainingLoss* are good potential
% models. To export a selected model to the MATLAB workspace, right-click
% the corresponding row and select *Export Training Output*. In the Export
% dialog box, name the variable and click *OK*.
% Given the randomness in the experiment design for collecting data (random sample generation for |blower_Ki|, |blower_Kp|, |compressor_Ki|, |compressor_Kp|, |heater_max_power|, |ptc_max_power|, and 
% |vehSpeedMax| parameters), the exact model performance may vary.
%%
% To skip all steps in this example and to directly use the exported training output, load the trained MLP Network.
load('BEV_trainedMLP.mat');
%%
% The trained MLP network and the associated data including normalization
% details are stored in the exported |trainingOutput_MLP| variable.
%%
trainingOutput_MLP
%%
% The MLP network normalizes the input and output values for training. 
% Extract the normalization values for the input parameters |blower_Ki|, |blower_Kp|, |compressor_Ki|, |compressor_Kp|, |heater_max_power|, |ptc_max_power|, and |vehSpeedMax|.
%%
meanX_mlp = trainingOutput_MLP.Normalization.Mu(1,1:7);
stdX_mlp = trainingOutput_MLP.Normalization.Sigma(1,1:7);
%%
% Extract output normalization for energy consumption.
%%
meanY_mlp = trainingOutput_MLP.Normalization.Mu(1,8);
stdY_mlp = trainingOutput_MLP.Normalization.Sigma(1,8);
%%
% Load an independent test data set.
%%
load('BEV_testData.mat');
%%
% Normalize input parameters using the input normalization.
%%
inputParametersN = (inputParameters - meanX_mlp)./stdX_mlp;
%%
%% Use the Trained ROM
% Perform inference on the trained AI-based surrogate model and capture the
% inference timing.
%
%%
net = trainingOutput_MLP.Network;
tic;
predConsumption = predict(net,inputParametersN(1,1:7));
toc;
%%
% The trained surrogate model completes inference for one simulation of the drive-and-charge scenario 
% (that is, simulation of the BEV traveling 700 kms for 8.33 hours) in approximately 0.5 seconds, while 
% the original virtual vehicle model takes about three minutes. This improvement in speed makes the surrogate 
% model ideal for rapid trade-off analysis and iterative optimization.
%
% Compare predicted energy consumption with the actual energy consumption.
%%
actualConsumption
predConsumptionDN = predConsumption*stdY_mlp+meanY_mlp
%%
%
% To determine the design parameters of the thermal management system that minimize the overall energy consumption, you can use the trained static ROM within an optimization loop.
% You can further verify the identified design parameters as part of the optimization process by plugging them into the original virtual vehicle model in Simscape.
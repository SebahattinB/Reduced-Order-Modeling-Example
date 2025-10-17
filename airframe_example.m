%% Reduced Order Model of an Airframe
%
% This example shows how to create a discrete-time neural state-space (NSS)
% model of an airframe modeled in Simulink(R). The example covers using the
% Reduced Order Modeler app to design experiments and collect data from the
% Simulink model, how to train a model using the collected data, and how to
% implement the trained model in Simulink. The trained model can then be
% used as a prediction model in model predictive control or as a virtual
% sensor, both of which can then be deployed to hardware.
% 

% Copyright 2023 The MathWorks, Inc.

%% Airframe Model
%
% The |airframe| Simulink model describes the pitch axis dynamics of an
% airframe over a range of operating conditions. The model includes the earth
% coordinates $(X_e,Z_e)$, the body coordinates $(u,w)$, the pitch angle
% $\theta$, and the pitch rate $q = \dot\theta$. The following figure
% summarizes the relationship between the inertial and body frames, the
% flight path angle $\gamma$, the incidence angle $\alpha$, and the pitch
% angle $\theta$.
%
% <<gsautopilot.png>>

%%
% The airframe dynamics are nonlinear and the aerodynamic forces and
% moments depend on speed $V$ (not shown at the top level of the model) and
% incidence $\alpha$. The model simulates a scenario with constant thrust along the
% body frame (U-axis) and includes a fin deflection input $\delta$. The model
% outputs the incidence angle $\alpha$, acceleration along the body frame
% $Ax$, acceleration perpendicular to the body frame $Az$, and pitch rate
% $q = \dot\theta$.

%%
% Open the model and run a baseline simulation.

open_system("airframe")
sim("airframe")

%%
% Create an NSS model to capture the system dynamics from
% $\delta$, to $\alpha$, $Ax$, $Az$, and $q$.
%
% Open the Reduced Order Modeler app to start this process.

reducedOrderModeler("airframe")

%% Collect Data from the Airframe Model
%
% The Reduced Order Modeler app lets you specify the inputs and outputs of
% the reduced-order model (ROM), design experiments to simulate the
% Simulink model and collect data, and use the collected data to train a
% ROM.
%
% The first step is to specify the ROM inputs and outputs. In the app, on
% the *Reduced Order Model* tab, click *New Session*. In the Select ROM I/Os
% dialog box, select:
%
% * |delta| signal as a simulation and ROM input
% * |alpha|, |ax|, |q|, |az| signals as ROM outputs
% * |alpha_ini|, |q_ini|, |theta_ini|, |v_ini| parameters as simulation
% inputs. These parameters are used in the |airframe/Airframe
% Model/EOM/ Equations of Motion  (Body Axes)| block to set the model initial
% conditions.
% 
% <<selectio.png>>
%
% <<eomblock.png>>


%%
% Selecting the |alpha_ini|, |q_ini|, |theta_ini|, |v_ini| parameters as
% simulation inputs allows you to collect data from different combinations
% of airframe initial conditions. You also collect data for different
% |delta| signals, which you specify as a ROM input.
%
% Create experiments to collect data. To specify how to vary the |delta|
% signal and |alpha_ini|, |q_ini|, |theta_ini|, |v_ini| parameters, on the
% *Reduced Order Model* tab, click *New Experiment*.
% 
% In the *Configure Experiments* pane, on the *Signals* tab, specify the
% experiment settings for |delta|. Use a random pulse sequence with 20
% pulses and pulse width of 1 second. From the baseline simulation above,
% the |delta| signal is in the range +/-0.2. Set the |delta| *Min* and *Max*
% values accordingly. Set the *Signal Injection Mode* to |Replace|, which
% means that the pulse sequence replaces the |delta| signal during the simulation.
%
% <<expsetup_1.png>>
%
% On the *Parameters* tab, configure the experiment settings for the
% |alpha_ini|, |q_ini|, |theta_ini|, |v_ini| parameters. Use uniform
% distributions for each parameter and sample parameter combinations using
% |Latin Hypercube| sampling. Create 15 samples. Select limits for each parameter
% based on the signal ranges from the baseline simulation.
%
% * |alpha_ini| in range [-20 20]*pi/180
% * |q_ini| in range [-0.4 0.4]
% * |theta_ini| in range [-1.5 0.5]
% * |v_ini| in range [690 1200]
%
% This experiment definition produces 15 simulation runs. You simulate the
% model once for each combination of parameter values (model initial
% condition) and apply the same random pulse sequence for the |delta|
% signal in each simulation.
%
% <<expsetup_2.png>>
%
% The defined experiment runs the model from random initial conditions and
% applies a |delta| signal that is a random pulse sequence with pulse
% amplitudes in the range [-0.2 0.2]. This experiment configuration drives
% the airframe into different operating regions from the initial condition.
% Add a second experiment with |delta| set to a shorter random pulse
% sequence with smaller amplitudes. Set the number of pulses to 10 and the
% minimum/maximum to [-0.01 0.01]. This experiment collects more data
% around the initial condition using small-amplitude |delta| signals, which is
% more common (for example, see the |delta| signal in the baseline
% simulation). Keep the parameter specification as before (uniform
% distributions, |Latin Hypercube| sampling, 15 samples).
%
% <<expsetup_3.png>>

%%
% You can skip to this step in the example and load preconfigured
% experiments by loading the |airframe_ROMsession_expsetup.mat| session
% file in the app. The example session files are located in the add-on
% example folder that you can find by typing |which
% airframe_ROMsession_expsetup.mat| in MATLAB(R). To open a session, click *Open
% Session*.

%%
% The two experiments define a total of 30 simulations. If you have Parallel 
% Computing Toolbox(TM) software, you can run these simulations in parallel. Click *Simulation
% Options* and, in the dialog, select *Use Parallel* and click *Ok*. If the parallel pool is
% not already enabled, at the MATLAB command line, type
% |parpool('local')|.
% 
% To run the simulations, click *Run Simulations*.
%
% <<simresult.png>>

%%
% To skip the simulations, you can open the 
% |airframe_ROMsession_results.mat| session file.


%% Create a Discrete-Time Neural State-Space Model
%
% Use the data collected from the experiments to create a discrete-time neural state-space
% model. On the *Reduced Order Model* tab, in the *Create Model* gallery,
% click *Neural State Space* and select both sets of experiment results to
% export. Doing so opens the Experiment Manager app. In the dialog box, select |New
% Project| and choose a suitable name and folder location. Experiment
% Manager creates an experiment to train a discrete-time neural
% state-space model using the collected data.
%
% <<em_setup_1.png>>
%

%%
% Experiment manager sweeps over different hyperparameters to train
% different models and find models that work best. Set the hyperparameters
% as follows:
%
% * Set |NumberInputLags| to [0 1] — Number of lags for input signals.
% * Set |NumberOutputLags| to [0 1 2] — Number of lags for output signals. 
% * Set |NumberLayers| to [2 3] — The number of layers to use in the multi-layer
% perceptron used in the NSS model. 
% * Set |NumberUnits| to [16 32 64] — The number of units to use in each layer.
% * Set |SampleRate| to [100] — The sample rate of the discrete neural state-space model. 
%
% For a variable x(k), the number of lags specifies what lagged versions of
% the variable to use in the model, for example, [x(k) x(k-1) ...]. Lagged
% variables are added to the states of the NSS model.

%%
% In addition to the hyperparameters, you can also edit the function used
% to train the NSS model. To open the training function, in the
% *Training Function* section, click *Edit*. For this model, change the default split of training and test
% data from 20% to 10%, by setting |testSplit| to |10| on line 8. You can change
% additional settings, such as the maximum number of epochs to use during
% training or the network initialization options.

%%
% Train the different models. To train the models in parallel, on the
% *Experiment Manager* tab, in the
% *Execution* section, set *Mode* to *Simultaneous*, and click *Run*.

%%
% Each trained model is shown as a row in the experiment results table. The
% value of the hyperparameters for each model are shown along with model
% performance metrics.
%
% * *Loss* is the mean-absolute error minimized during training. The
% training data is split into mini batches of 20 data points each and the
% the mean-absolute error is the error for all batches.
% * *TrainingMSE* is the mean-squared error of the trained model, computed
% using outputs from simulations of the original training data signals. The
% training data signals were used to train the model.
% * *TestMSE* is the mean-squared error of the trained model, computed
% using outputs from simulations for the original test data signals. The
% test data signals were not used to train the model.

%%
% Sort the trained models by *TestMSE* in ascending order by clicking the
% *TestMSE* column header. 
%
% <<em_training_1.png>>
%

%%
% Models with low *TestMSE*, comparable *TrainingMSE*, and low *Loss* are
% good potential models. To export a selected model to the MATLAB
% workspace, right-click the corresponding row. Given the randomness in the
% experiment design for collecting data (random pulse sequence for |delta|
% and |Latin Hypercube| sampling for the parameters) and NSS
% initialization, exact model performance can vary. Rerunning the training
% experiment but restricting the input/output lag hyperparameters to values
% that produced good fits (from experimentation [0 1] lags gave best
% performance) can result in models with better fits.


%% Use Trained Neural State-Space Model in Simulink
%
% Once you export a trained model, you can use the exported model in a
% Simulink model and compare the results to the original model. The
% |airframeNSS| model includes the original airframe model and blocks to
% implement the trained NSS model.
%
open_system("airframeNSS")

%%
% Load a previously trained model that had a good performance fit.
load('trainedModel.mat')

%%
% The trained model and associated data are stored in the |trainingOutput|
% variable.
trainingOutput

%%
% This trained model uses 1 input lag and 0 output lag. Use this to extract
% normalization, initial state, and output selection information.
nInLag = 1;
nOutLag = 0;

%%
% The NSS model normalizes the input and output signals.
% Extract the normalization data to use in the Simulink model blocks
% |airframe/Normalize| and |airframe/De-Normalize|.
%
% Normalization data for the input/output variables is stored in
% |trainingOutput.Normalization.Mu| and
% |trainingOutput.Normalization.Sigma|.

trainingOutput.Normalization.Mu

%%
% Input normalization is needed for the delta input.
nMu = trainingOutput.Normalization.Mu{1,1};
nSigma = trainingOutput.Normalization.Sigma{1,1};

%%
% Output normalization is needed for the output signals and any lagged
% inputs.
%
dnMu = trainingOutput.Normalization.Mu{1,1+nInLag+1:end}';
dnSigma = trainingOutput.Normalization.Sigma{1,1+nInLag+1:end}';
if nInLag > 0
    %Add normalization for input lags which are at the end of the state
    %vector
    dnMu = [dnMu; ...
        trainingOutput.Normalization.Mu{1,2:(1+nInLag)}'];
    dnSigma = [dnSigma; ...
        trainingOutput.Normalization.Sigma{1,2:(1+nInLag)}'];
end

%%
% Set the NSS initial condition and normalize. The model
% state order is stored in the model.
trainingOutput.NSSModel.StateName

%%
% Set the initial condition.
x0_nss = [...
    0*ones(nOutLag+1,1); ...    %alpha
    35.7*ones(nOutLag+1,1); ... %ax
    0*ones(nOutLag+1,1); ...    %q     
    0*ones(nOutLag+1,1); ...    %az
    0*ones(nInLag,1)];          %delta(t-1)
x0_nss = (x0_nss-dnMu)./dnSigma;

%%
% The NSS model outputs the state and lagged states, which
% are also lagged outputs. For this example, output only the lagged state
% by modifying the |airframe/Selector| block properties.
%
nOut = size(x0_nss,1); %All states
outIdx = 1 + (0:3)*(nOutLag+1); %Index into x(t) states

%%
% Run the model. The model scopes plot the output of both the original model and the NSS
% model.
sim("airframeNSS")

%%
% You trained the NSS model using |delta| signals that were pulse sequences.
% However, in this simulation, you use a realistic |delta| signal generated
% by a controller. The trained NSS model is able to
% generalize to this signal, which provides additional confidence in the
% model. To further improve the model, you can add experiments in the
% Reduced Order Modeler app and use the collected data to retrain models.
%
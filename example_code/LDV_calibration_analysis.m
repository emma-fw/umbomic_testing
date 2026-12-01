% modified from example_analysis.m by AZosuls 2026. Comments added to make
% it more clear what is happening. 
% For LDV calibration we use an LDV to measure velocity of an accelerometer
% mounted to a shaker. The shaker is powered by a Crown D-75. The Crown
% input is from a NI PXI using Mike Ravicz HighFrequency measurement
% Labview program. The NI digitizes the signal from the Accelerometer
% charge amplifier, the output voltage of the crown amplifier, the output
% of the LDV. The 4th channel is left not connected.

%% Set Up
%% ~~INSTRUMENT SETTINGS , CHECK TO BE SURE THEY MATCH YOUR SITUATION!! ~~~~
%LDVsens_mPsPv = 0.005;  %sensitivity of your LDV in m/s/V. Usually 0.002 or 0.005

% Suppress warning messages , why do we suppress warnings?
warning off

[fileName, filePath] = uigetfile('*.txt');
LDVsens_mPsPv = input('Enter LDV sensitivity in m/s/v:  ');
dirr = pwd;
% Modify to reflect name of file where data is (replace data_folder)
%data_dir = "data/ew106_04_29_2026/";
%data_dir2 = "data/ew105_4_22_26/";

% Load transfer functions
tfs = load('common_tfs_AZ.mat').tfs;
%tfs.integrator = s
% Assign channels:
% Ch1: Reference Microphone ("probe"), units of pressure (Pa)
% Ch2: UmboMic ("cant"), units of charge (C)
% Ch3: Laser Doppler Vibrometer ("ldv"), units of velocity (m/s)
% Ch4: Crown amplifier ("amp"), units of volts (V)
names = {'probe', 'accel', 'ldv', 'amp'};
units = {'Pa', 'm/s', 'm/s', 'V'};

% Assign channel transfer functions (TF)
% If Ch1 ref mic is set to 20dB, use logain. If set to 40dB, use higain.
%for LDV cal, ch1 is not connected
% accelerometer is on Ch2 with units m/s^2 so we need to integrate
%LDV is on ch3 with calibration to m/s
%crown amp is on ch4 calibrated to volts. Use this for diagnostics
% we want ground truth ./ LDV response so this will be
% s*Ch2./ Ch3
higain = {1, 1/tfs.LDV_cal_BKaccel2080278, LDVsens_mPsPv, 1};
%higain = {1/(100*tfs.cal_10_31_25), 1/tfs.higain, LDVsens_mPs, 1};
%logain = {1/(10*tfs.cal_10_31_25), 1/tfs.higain, LDVsens_mPs, 1};

% Define s as complex frequency domain
clear s;
s = tf('s');

% Load Data

% Example loading 4 channel data
data1 = pxi_to_frd(strcat(filePath,fileName), names, units, higain);
%%data2 = pxi_to_frd(data_dir+"f1344.txt", names, units, higain);

% Example loading noise data
%data1_nf1 = pxi_wvf_noise(data_dir2+'f1431wvf.txt',0,10)/tfs.higain;
%data1_nf1 = third_octave_normalize(data1_nf1);

%% Plot UmboMic Output re Displacement (Bench or cadaveric)
% Compensate for LDV delay
f = data1.Frequency;
% hand calibrated tau or time delay for each setup and setting
%tau has units of seconds and can be determined by looking at group delay
%tau = 0.045e-3;  %not sure where this came from.
% 'Better' LDV is CLV1000 Serial number 1062914. Optical bench is in a
% black box outside the rack.
%tau = -6.5e-5;    %Better CLV at 5kHz LPF, .005 m/s/v sens
tau = -9e-6;    %Better CLV at 50kHz LPF, .005 m/s/v sens
%tau = -17e-6;    %Better CLV at 20kHz LPF, .005 m/s/v sens
%tau = -2.5e-6;    %Better CLV at no LPF, .005 m/s/v sens

% 'Worse' LDV is CLV1000 #5051762. This one has a very dim laser spot. The
% optical bench is built into the rack. IE the fiber comes from the rack'
%tau = -4.3e-5; % worse CLV at no LPF, .002 m/s/v sens.
%tau = -4.6e-5; % worse CLV at 100kHz LPF, .002 m/s/v sens.
%tau = -5.8e-5; % worse CLV at 20kHz LPF, .002 m/s/v sens.
%tau = -1.04e-4; % worse CLV at 5kHz LPF, .002 m/s/v sens.
% if you dont know the proper time delay set it to zero and fix later
tau = 0;
%compute the delay TF
H_delay = frd(exp(-1j*2*pi*f*tau), f, 'FrequencyUnit', 'Hz');

figure;
clf;
t = tiledlayout(3,1);
nexttile([2,1]);

% delay the LDV data and divide by 'ground truth accelerometer velocity to
% check the calibration
data1_s = (H_delay*data1('ldv'))/data1('accel');

%compute group delay as the negative of the derivative of phase/omega
grpDelay = -diff(angle(data1_s.ResponseData(:)))./ diff(f*2*pi);

%data2_s = (H_delay*data2('cant')*s)/data2('ldv');

% Plot Magnitude
loglog_pxi_frd(data1_s, 1, 1, 'Linewidth', 4);
%loglog_pxi_frd(data2_s, 1, 1e6, 'Linewidth', 4);

%legend('Shrew 1', 'Shrew 2')
xlabel('Frequency [kHz]')
ylabel('LDV vel re BKaccel vel [m/s/m/s]')
xlim([100, 10e3])
% ylim([1e-1,1e1]) % Change if needed
title(['LDV calibration ', fileName])

% Plot Phase
nexttile([1,1])

data1_s_p = angle(data1_s.ResponseData(:));
semilogx(f(f >= 100), unwrap(data1_s_p(f >= 100))*180/pi,'Linewidth', 4);
hold on;
%data2_s_p = angle(data2_s.ResponseData(:));
%semilogx(f(f >= 100), unwrap(data2_s_p(f >= 100))*180/pi,'Linewidth', 4);
%hold on;


grid on;
xlim([100,1e4])
% ylim([-10,0])
xlabel('Frequency [Hz]')
ylabel('Phase [degrees]')

improvePlot(900,600); % Changes plot dimensions
fontsize(20,"points")

% plot group delay
figure;semilogx(f(2:end),grpDelay)
title(['Group delay ', fileName])

%% Plot Noisefloors
figure(2);
clf;

loglog_pxi_frd(data1_nf1, 1, 1e15,'Linewidth', 3);

xlabel('Frequency [kHz]')
ylabel('Charge [fC]')
xlim([100, 10e3])
title('Noisefloor')

improvePlot(900,600); % Changes plot dimensions
fontsize(20,"points")

%% Plot UmboMic Output re Ear Canal Pressure (cadaveric)
figure(3)
clf
t = tiledlayout(3,1);
nexttile([2,1])

data1_sec = data1('cant')/data1('probe');
data2_sec = data2('cant')/data2('probe');

loglog_pxi_frd(data1_sec, 1, 1e15, 'Linewidth', 4);
loglog_pxi_frd(data2_sec, 1, 1e15, 'Linewidth', 4);

xlim([100, 10e3])
% ylim([1,100])
title('Sensitivity')
xlabel('Frequency [Hz]')
ylabel('Charge re EC Pressure [fC/Pa]')

nexttile([1,1])
data1_sec_p = angle(data1_sec.ResponseData(:));
semilogx(f(f >= 100), unwrap(data1_sec_p(f >= 100))*180/pi,'Linewidth', 4);
hold on;
data2_sec_p = angle(data2_sec.ResponseData(:));
semilogx(f(f >= 100), unwrap(data2_sec_p(f >= 100))*180/pi,'Linewidth', 4);
hold on;

grid on;
xlim([100,1e4])
% ylim([-10,0])
xlabel('Frequency [Hz]')
ylabel('Phase [degrees]')

improvePlot(900,600); % Changes plot dimensions
fontsize(20,"points")



%% Plot Umbo Displacement re Ear Canal Pressure (cadaveric)
% Compensate for LDV delay
f = data1.Frequency;
tau = 0.045e-3;
H_delay = frd(exp(-1j*2*pi*f*tau), f, 'FrequencyUnit', 'Hz');

figure(4)
clf;
t = tiledlayout(3,1);
nexttile([2,1]);

data1_u = data1('ldv')/(H_delay*s*data1('probe'));
data2_u = data2('ldv')/(H_delay*s*data2('probe'));

loglog_pxi_frd(data1_u, 1, 1e9, 'Linewidth', 4);
loglog_pxi_frd(data2_u, 1, 1e9, 'Linewidth', 4);

xlim([100, 10e3])
% ylim([0.1,100])
title('Umbo Displacement')
xlabel('Frequency [Hz]')
ylabel('Displacement re EC Pressure [nm/Pa]')

% Plot Phase
nexttile([1,1])
data1_u_p = angle(data1_u.ResponseData(:));
semilogx(f(f >= 100), unwrap(data1_u_p(f >= 100))*180/pi,'Linewidth', 4);
hold on;

data2_u_p = angle(data2_u.ResponseData(:));
semilogx(f(f >= 100), unwrap(data2_u_p(f >= 100))*180/pi,'Linewidth', 4);
hold on;

grid on;
xlim([100,1e4])
% ylim([-10,0])
xlabel('Frequency [Hz]')
ylabel('Phase [degrees]')

improvePlot(900,600); % Changes plot dimensions
fontsize(20,"points")
s = tf('s');
ee = 1.602e-19;
%fs = 40000;  %sample rate of the ADC or data
tfs.s = s;

tfs.logain = 1.91e12 * (1 - 1/(s*0.01 + 1))^2;
tfs.logain.InputUnit = {'C'};
tfs.logain.OutputUnit = {'V'};

tfs.higain = (s*0.01 + 1) / (s*0.001 + 1) * tfs.logain;
tfs.higain.InputUnit = {'C'};
tfs.higain.OutputUnit = {'V'};

tfs.single = 5e12 * (1 - 1/(s*20e-3 + 1)) * (1 - 1/(s*10e-3 + 1)) * (1 - 1/(s*1e-3 + 1));
tfs.single.InputUnit = {'C'};
tfs.single.OutputUnit = {'V'};

tfs.a_weight = 7.39705e9 * s^4 / (...
    (s + 129.4)^2 * (s + 676.7) * (s + 4636) * (s + 76655)^2);

% The pressure sensitivity of 1.52e-3 V/Pa needs to be obtained
% experimentally during calibration

%these two tfs were commented out by AZ on 1 Dec 2026 cuz I cant find the Ayeiser
%daters
%tfs.cal_03_02 = generate_cal(...
%    'ayeiser_data/2022_03_02_probe_calibration/f8.txt', ...
%    {'bayer', 'mic', 'ref'},...
%    1.52e-3, 16);

%tfs.cal_green_10_31_25 = generate_cal(...
%    'data2/mic_calibration_green_10_31_25/f2.txt', ...
%    {'mic', 'ref'},...
%    1.52e-3, 16);

% B&K accelerometer attached to shaker used to test LDVs- AZ 1 Dec 2026
% the accelerometer is serial number 2080278 referred to as the newer
% accelerometer by JRR. This accelerometer is attached to a B&K mini shaker
% for these calibration. The accelerometer is connected to a B&K type 2525
% charge amp. The 2525 gain was set to 20 dB. The accelerometer calibration
% is 3.115 mV/ G or 0.3177 mv/m/s^2 . SO we want to divide the output of this
% 2525 charge amp by (0.003115*10) to convert the PXI volts to m/s^2. Then
% we want to integrate to convert acceleration to velocity to match the
% LDV. To keep convention, in the analysis script we use these transfer
% functions in the denominator IE (1/ tfs) so here we will multiply the
% calibration and multiply by s
gainBK2525 = 10; %V/V
HPfilterCornerBK2525 = 30; % Hz this is the built in 3rd order HPF 
sensAccelerometer = 0.0003177;  %V/m/s^2 
[b,a] = butter(3, (HPfilterCornerBK2525* 2 *pi), 'high', 's');  % 's' for analog
BKHPtf = tf(b, a);
tfs.LDV_cal_BKaccel2080278 = s * (gainBK2525.*sensAccelerometer) * BKHPtf;
tfs.LDV_cal_BKaccel2080278.OutputUnit = {'m/s'}; %output is velocity cuz we integrated
tfs.LDV_cal_BKaccel2080278.InputUnit = {'V'}; %input is volts from Charge amp ouput
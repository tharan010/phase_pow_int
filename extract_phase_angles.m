%% 
% Suresh & Hussain 2023
% Extract phase angles
% Script extracts phase angles for each phase accuracy
% Plots polar histogram
% Circular statistics - vtest, wwtest

% sjh and ts checked together on 2/13/2023 - all good 

clc; clear all;
addpath('C:\Users\ts39233.AUSTIN\Box\SMNP_Lab\script_library\toolboxes\CircStat2012a');

sub = {'S1001','S1002','S1003','S1004','S1005','S1006','S1007','S1008','S1009','S1010','S1011','S1012','S1013','S2001','S2002','S2003','S2004','S2005','S2006','S2007','S2008','S2009','S2010'};

% for jj = 1:numel(sub)
%     angles = phase_accuracy(sub{jj});
%     phase_angles = [phase_angles,angles];
%     disp(['Done sub: ', num2str(jj)])
% end

phase_angles = [];
for i = 1:numel(sub)
    cd(['C:\Users\ts39233.AUSTIN\Box\SMNP_Lab\personnel\tharan\skill_phase_mep\Skill+Phase Data\' sub{i}]);
%     p = load([sub{i} '_peak_angles.mat']);
%     t = load([sub{i} '_trough_angles.mat']);
    r = load([sub{i} '_random_angles.mat']);
    phase_angles = [phase_angles; r.inst_phase];
end

peak = phase_angles(:,1);
trough = phase_angles(:,2);
random = phase_angles(:,3);

figure();
subplot(1,3,1)
polarhistogram(peak(:),30,'FaceColor','#c60e0e','FaceAlpha',0.9); title('Peak');
subplot(1,3,2)
polarhistogram(trough(:),30,'FaceColor','#0077ff','FaceAlpha',0.8); title('Trough');
subplot(1,3,3)
polarhistogram(random(:),30,'FaceColor','#03b137','FaceAlpha',0.7); title('Random');

%mean
[peak_avg peak_ul peak_ll]=circ_mean(peak);
[trough_avg trough_ul trough_ll]=circ_mean(trough);
[random_avg random_ul random_ll] = circ_mean(random);

peak_mean=circ_rad2ang(peak_avg);
peak_upper=circ_rad2ang(peak_ul);
peak_lower=circ_rad2ang(peak_ll);

trough_mean=circ_rad2ang(trough_avg)+360;
trough_upper=circ_rad2ang(trough_ul)+360;
trough_lower=circ_rad2ang(trough_ll)+360;

random_mean = circ_rad2ang(random_avg);
random_upper = circ_rad2ang(random_ul);
random_lower = circ_rad2ang(random_ll);


%Run circular uniformity test - vtest
[pval, v] = circ_vtest(peak, 90)
[pval, v] = circ_vtest(trough, 270)
[pval, v] = circ_vtest(random, 0)

%Run circular uniformity test - Rayleigh's test (Small p-value indicates to
%reject Ho (that the data is normally distributed)
[pval, v] = circ_rtest(peak)
[pval, v] = circ_rtest(trough)
[pval, v] = circ_rtest(random)

%Run Watson-Williams Test (Parametric paired-test)
[pval, p] = circ_wwtest(peak,trough) %p-value of 0 --> reject Ho that data come from same distribution and have same means
[pval, p] = circ_wwtest(peak,random)
[pval, p] = circ_wwtest(trough,random)


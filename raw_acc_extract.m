%% 
% Suresh & Hussain 2023
% Script to extract hjorth transformed data during accuracy recording with
% NO TMS.

clc; clear;

% sjh and ts checked on 2/13/2023 - all good 

addpath(['C:\Users\ts39233.AUSTIN\Box\SMNP_Lab\script_library\toolboxes\fooof_mat-master\fooof_mat']);
addpath(['C:\Users\ts39233.AUSTIN\Box\SMNP_Lab\script_library\toolboxes\fieldtrip-20201214\']);

ft_defaults;

sub = {'S1001','S1002','S1003','S1004','S1005','S1006','S1007','S1008','S1009','S1010','S1011','S1012','S1013','S2001','S2002','S2003','S2004','S2005','S2006','S2007','S2008','S2009','S2010'};

phases={'Peak','Trough','Random'};

for jj = 1:numel(sub)
    
    subjname = sub{jj};
    
    for p = 1:numel(phases)
        cd(['C:\Users\ts39233.AUSTIN\Box\SMNP_Lab\personnel\tharan\skill_phase_mep\Skill+Phase Data\' subjname]);
        cfg=[];
        cfg.dataset=[subjname '_' phases{p} 'Accuracy.eeg'];
        hdr=[subjname '_' phases{p} 'Accuracy.vhdr'];
        cfg.channel='all';
        raw=ft_preprocessing(cfg);
        
        % segment data
        cfg=[];
        cfg.dataset=[subjname '_' phases{p} 'Accuracy.vhdr'];
        cfg.trialdef.eventtype='Stimulus';
        cfg.trialdef.eventvalue='A';
        cfg.trialdef.prestim=0.5;
        cfg.trialdef.poststim=0.5;
        cfg=ft_definetrial(cfg);
        trl=cfg.trl;
        ft=ft_redefinetrial(cfg,raw);
        
        % select eeg data
        cfg=[];
        cfg.channel={'C3','FC1','FC3','CP1','CP3'};
        eeg=ft_selectdata(cfg,ft);

        cfg=[];
        cfg.bpfilter='yes';
        cfg.bpfreq=[8 13];
        cfg.bpfilttype='but';
        cfg.bpinstabilityfix='split';
        cfg.demean='yes';
        cfg.detrend='yes';
        cfg.bpfiltord = 2;
        eeg1=ft_preprocessing(cfg,eeg);
        
        eeg=eeg1;
        
        % demean and detrend eeg data
        cfg=[];
        cfg.demean='yes';
        cfg.detrend='yes';
        eeg=ft_preprocessing(cfg,eeg);
        
        % hjorth transform eeg data
        for trl=1:numel(eeg.trial)
            hjorth(:,trl)=eeg.trial{trl}(1,:) - ((eeg.trial{trl}(2,:)+eeg.trial{trl}(3,:)+eeg.trial{trl}(4,:)+eeg.trial{trl}(5,:))/4);
            hjorth(:,trl)=detrend(hjorth(:,trl),'linear');
            hjorth(:,trl)=detrend(hjorth(:,trl),'constant');
        end
        
        % plot prestimulus averages
    %     figure;
    %     plot(mean(hjorth,2)); xline(2501);
    %     title([phases{p} ' Accuracy - ' phases{p}]);
    %     pause; close all
    
        save([subjname '_' phases{p} '_filt.mat'], 'hjorth', '-v7.3');
    end
end

%% accuracy plot

all_peak = [];
all_trough = [];
all_random = [];

for jj = 1:numel(sub)
    subjname = sub{jj};
    cd(['C:\Users\ts39233.AUSTIN\Box\SMNP_Lab\personnel\tharan\skill_phase_mep\Skill+Phase Data\' subjname]);
    
    z = load([subjname '_Peak_raw.mat']);
    all_peak = [all_peak; mean(z.hjorth,2)'];
    
    z = load([subjname '_Trough_raw.mat']);
    all_trough = [all_trough; mean(z.hjorth,2)'];
    
    z = load([subjname '_Random_raw.mat']);
    all_random = [all_random; mean(z.hjorth,2)'];
end

save('all_peak_acc_raw.mat', 'all_peak', '-v7.3');
save('all_trugh_acc_raw.mat', 'all_trough', '-v7.3');
save('all_random_acc_raw.mat', 'all_random', '-v7.3');


peak = mean(all_peak);
trough = mean(all_trough);
random = mean(all_random);
d = [peak trough random];
d = d';
% topoplot_exploration_for_tharan.m

clc; 
clearvars;
% addpath('/Users/sjh3726/Library/CloudStorage/Box-Box/SMNP_Lab/script_library/toolboxes/fieldtrip-20201214');
% addpath('/Users/sjh3726/Library/CloudStorage/Box-Box/SMNP_Lab/script_library/functions/downloaded');
addpath('/Users/ts39233.AUSTIN/Box/SMNP_Lab/script_library/toolboxes/fieldtrip-20201214');
addpath('/Users/ts39233.AUSTIN/Box/SMNP_Lab/script_library/functions/downloaded');
subjname = {'S1001','S1002','S1003','S1004','S1005','S1006','S1007','S1008','S1009','S1010' ,'S1011', 'S1012','S1013','S2001','S2002','S2003','S2004','S2005','S2006','S2007','S2008','S2009','S2010'};

phase={'Peak','Trough','Random'}; 
chan={'C3','FC1','FC5','CP1','CP5'}; % left motor 
layout='elec1005.lay';

for jjj=1:numel(subjname)
    
    cd(['/Users/ts39233.AUSTIN/Box/SMNP_Lab/personnel/tharan/skill_phase_mep/Skill+Phase Data/' subjname{jjj}]);
    
    for ppp=1:numel(phase)
        
        cfg=[]; % unsegmented 
        cfg.dataset=[subjname{jjj} '_' phase{ppp} 'Accuracy.eeg']; %% for example: 001_phaseaccuracy_peak_sequence
        hdr=[subjname{jjj} '_' phase{ppp} 'Accuracy.vhdr'];
        cfg.channel= 'all'; % for a full analysis, we would load all channels : 'all'
        all_raw{ppp}=ft_preprocessing(cfg);

        cfg=[]; %segment
        cfg.dataset=[subjname{jjj} '_' phase{ppp} 'Accuracy.vhdr'];
        cfg.trialdef.eventtype='Stimulus'; % change these to match sent markers as needed, can find this in .vmrk file
        cfg.trialdef.eventvalue='A';
        cfg.trialdef.prestim=3.0; % seconds
        cfg.trialdef.poststim=3.0;
        cfg=ft_definetrial(cfg);
        trl=cfg.trl;
        seg{ppp}=ft_redefinetrial(cfg,all_raw{ppp});
        
        cfg=[];
        cfg.demean='yes';
        cfg.detrend='yes';
        raw_tmp{ppp}=ft_preprocessing(cfg,seg{ppp});
        
        % select channels
        cfg=[];
        cfg.channel={'all','-EMG1','-EMG2'};
        raw_tmp{ppp}=ft_preprocessing(cfg,raw_tmp{ppp});
        
        % reref
        cfg=[];
        cfg.reref='yes';
        cfg.refchannel='all';
        reref{ppp}=ft_preprocessing(cfg,raw_tmp{ppp});
        
        % filter into mu range
        cfg=[];
        cfg.bpfilter='yes';
        cfg.bpfilttype='but';
        cfg.bpfiltdir='twopass';
        cfg.bpfreq=[8 13];
        cfg.bpinstabilityfix='split';
        cfg.demean='yes';
        cfg.detrend='yes';
        filt{ppp}=ft_preprocessing(cfg,reref{ppp}); 
        
        % create timelocked averages
        cfg=[];
        avg{ppp}=ft_timelockanalysis(cfg,filt{ppp});  % order of conditions: peak, trough, random 
        
    end
    
    % plot topoplots
    cfg=[];
    cfg.parameter='avg';
    cfg.xlim=[-0.005 +0.005];
    cfg.layout=layout;
    
    cd ..
    cd Sara_topoplots
    subplot(1,3,1); ft_topoplotER(cfg,avg{1}); % peak
    subplot(1,3,2); ft_topoplotER(cfg,avg{2}); % peak
    subplot(1,3,3); ft_topoplotER(cfg,avg{3}); % peak
    saveas(figure(1),[subjname{jjj} '_filt_topo.fig']);
%     pause; 
    close all; 
    
    % create condition-specific structures for group-level data
    peak_avg{jjj}=avg{1};
    trough_avg{jjj}=avg{2};
    random_avg{jjj}=avg{3};
    
    clearvars -except subjname basedir phase chan jjj layout peak_avg trough_avg random_avg
    
end

cfg=[];
peak=ft_timelockgrandaverage(cfg,peak_avg{:});
trough=ft_timelockgrandaverage(cfg,trough_avg{:});
random=ft_timelockgrandaverage(cfg,random_avg{:});

cd ..
cd Sara_topoplots

save('PeakTopoplot.mat','peak_avg','-v7.3');
save('TroughTopoplot.mat','trough_avg','-v7.3');
save('RandomTopoplot.mat','random_avg','-v7.3'); 

figure
cfg=[];
cfg.parameter='avg';
cfg.xlim=[-0.005 +0.005];
cfg.zlim=[-2 +2];
cfg.colorbar = 'SouthOutside';
cfg.layout=layout;
subplot(1,3,1); ft_topoplotER(cfg,peak); % peak
title('Peak');
subplot(1,3,2); ft_topoplotER(cfg,trough); % trough
title('Trough');
subplot(1,3,3); ft_topoplotER(cfg,random); % random
title('Random');
saveas(figure(1),'group_average_topo.fig');
pause; close all;
    




   
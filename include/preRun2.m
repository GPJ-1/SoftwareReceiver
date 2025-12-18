function [channel] = preRun2(acqResults, settings)
 
channel                 = [];   
channel.PRN             = 0;    
channel.acquiredFreq    = 0;    
channel.codePhase       = 0;    
channel.status          = '-';   
load B3I_PRN.mat B3I_PRN;

 
channel = repmat(channel, 1, sum(acqResults.biaozhi > 0)); 

 %将比值从大到小排序，PRN按照比值大小降序
[junk, PRNindexes]          = sort(acqResults.psRatio, 2, 'descend');

 
for ii = 1:sum(acqResults.biaozhi > 0) 
    channel(ii).PRN          = PRNindexes(ii);
    
    channel(ii).acquiredFreq = acqResults.carrFreq(PRNindexes(ii));
    channel(ii).codePhase    = acqResults.codePhase(PRNindexes(ii));
    channel(ii).text=sprintf('Beidou-%02d-AreaB3',channel(ii).PRN);
    channel(ii).PN=B3I_PRN(channel(ii).PRN,:);

    
    channel(ii).status       = 'T';
end

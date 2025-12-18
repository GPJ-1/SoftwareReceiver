function [channel] = preRun(acqResults, settings)
 
channel                 = [];   
channel.PRN             = 0;    
channel.acquiredFreq    = 0;    
channel.codePhase       = 0;    
channel.status          = '-';   
load PN_BDS_Region.mat PN_BDS_Region;

 
channel = repmat(channel, 1, sum(acqResults.biaozhi > 0)); 

 
[junk, PRNindexes]          = sort(acqResults.psRatio, 2, 'descend');

 
for ii = 1:sum(acqResults.biaozhi > 0) 
    channel(ii).PRN          = PRNindexes(ii);
    channel(ii).acquiredFreq = acqResults.carrFreq(PRNindexes(ii));
    channel(ii).codePhase    = acqResults.codePhase(PRNindexes(ii));
    channel(ii).text=sprintf('Beidou-%02d-AreaB1',channel(ii).PRN);
    channel(ii).PN=PN_BDS_Region(channel(ii).PRN,:);

    
    channel(ii).status       = 'T';
end

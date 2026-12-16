rng(0); % same seed so the numbers come out the same every time
% Define the list of subjects.
subjects = {'BLNK_1001','BLNK_1002','BLNK_1005','BLNK_1006','BLNK_1008',...
    'BLNK_1009','BLNK_1011','BLNK_1012','BLNK_1013','BLNK_1014'};

% Define the stimulus properties
directions = {'S_peripheral','LminusM_MelSilent_peripheral'};
directionLabels = {'S','LminusM'};
phaseLabels = {'OnOff','OffOn'};
contrastLabels = {'Max'};
phases = [0,pi];
contrasts = {[0.7,0.1]};
nTrials = 8;

% Define plot properties
directionColors = {[0 0 1],[1 0 0]};
directionLineColors = {'b','r'};
directionPhaseFlip = {false,false};

dropboxBaseDir = getpref('combiExperiments','dropboxBaseDir');
projectName = 'PuffLight';
experimentName = 'modulate';
saveDir = fullfile(dropboxBaseDir,'BLNK_analysis',projectName,experimentName,'FitData');

% Combined-phase fit file keeps existing name; separate-phase file adds 'phaseSeparate'
fitFilePath = fullfile(saveDir, 'fourierFitResultsSession3.mat');
sepFitFilePath = fullfile(saveDir, 'fourierFitResultsSession3_phaseSeparate.mat');

recomputeFits = true; % Set to true to force recalculation

if ~exist(saveDir, 'dir')
    mkdir(saveDir);
end

if exist(fitFilePath, 'file') && exist(sepFitFilePath, 'file') && ~recomputeFits
    fprintf('Loading existing combined Fourier fits from:\n  %s\n', fitFilePath);
    loadedCombined = load(fitFilePath, 'fourierFitResults', 'subjects');
    fourierFitResults = loadedCombined.fourierFitResults;

    fprintf('Loading existing phase-separate results from:\n  %s\n', sepFitFilePath);
    loadedSep = load(sepFitFilePath, 'avgResults_phaseSeparate', 'subjects');
    avgResults_phaseSeparate = loadedSep.avgResults_phaseSeparate;
else
    fprintf('Computing Fourier fits and saving to:\n  %s\n  %s\n', fitFilePath, sepFitFilePath);
    results = cell(1, length(subjects));
    for ss = 1:length(subjects)
        % To check the results for each subject, set makePlotFlag to true, and
        % then uncomment the pause and close all steps below
        results{ss} = processModulateVideos(subjects{ss},...
            'directions',directions,...
            'directionLabels',directionLabels,...
            'phaseLabels',phaseLabels,...
            'phases',phases,...
            'contrastLabels',contrastLabels,...
            'contrasts',contrasts,...
            'nTrials',nTrials,...
            'directionColors',directionColors,...
            'makePlotFlag',false);
        %{
        pause
        close all
        %}
    end

    % 1) Phase-combined Fourier fits (used for polar and individual-variation plots)
    fourierFitResults = obtainFourierResults(results, 'separatePhases', false);
    save(fitFilePath, 'fourierFitResults', 'subjects');

    % 2) Phase-separate across-subject averages (used for separate-phase time-course plots)
    avgResults_phaseSeparate = acrossSubjectAverage(results, 'separatePhases', true);
    save(sepFitFilePath, 'avgResults_phaseSeparate', 'subjects');
end

% Plot across-subject time-course responses with phases on separate subplot rows
plotAvgResponses(avgResults_phaseSeparate, ...
    'directionColors', directionColors, ...
    'plotPhasesSeparately', true);

% Plot a summary of the phase-combined Fourier fits
plotSummaryPolar(fourierFitResults,...
    'directionColors',directionColors,...
    'directionLineColors',directionLineColors,...
    'directionPhaseFlip',directionPhaseFlip);

% Plot correlated individual variation in photoreceptor responses
plotIndividVariation(fourierFitResults,...
    'dirSets',{directionLabels([1,2])},...
    'contrastLabel',contrastLabels{1});

% Plot individual variation for L-M 
PlotIndividualVarOneDir(fourierFitResults, ...
    'directionLabel', directionLabels{2}, ...
    'contrastLabel', contrastLabels{1});
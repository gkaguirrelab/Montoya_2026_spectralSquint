recomputeFits = false; % Set to true to force recalculation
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

%%%%%%%%%%%%%%%%%%%%%%%%%
%% STATISTICAL SUMMARY %%
%%%%%%%%%%%%%%%%%%%%%%%%%

% Define stimulus temporal frequency in cycles per minute (CPM)
temporalFreqCPM = 1;
frequencyHz = temporalFreqCPM / 60;

% Conditions present in this dataset
condNames = directionLabels; % {'S', 'LminusM'}
contrastNames = contrastLabels; % {'Max'}

summaryData = struct();

fprintf('\n========================================================================================\n');
fprintf('                  MODULATION DATA SUMMARY (S & LminusM | Freq: %.1f cpm)              \n', temporalFreqCPM);
fprintf('========================================================================================\n');
fprintf('%-12s | %-8s | %3s | %-10s | %-10s | %-9s | %-8s | %-10s\n', ...
    'Direction', 'Contrast', 'N', 'Mean Amp', 'Amp SEM', 'Phase', 'Lead/Lag', 'Time (s)');
fprintf('----------------------------------------------------------------------------------------\n');

for dd = 1:length(condNames)
    dirName = condNames{dd};
    if ~isfield(fourierFitResults, dirName)
        warning('Direction "%s" not found in fourierFitResults. Skipping.', dirName);
        continue;
    end

    for cc = 1:length(contrastNames)
        cName = contrastNames{cc};
        if ~isfield(fourierFitResults.(dirName), cName)
            warning('Contrast "%s" not found under "%s". Skipping.', cName, dirName);
            continue;
        end

        % Extract raw subject vectors directly from fourierFitResults
        amps = fourierFitResults.(dirName).(cName).amplitude(:);
        phasesFit = fourierFitResults.(dirName).(cName).phase(:);

        % Convert subject polar coordinates to Cartesian (X, Y)
        [x, y] = pol2cart(phasesFit, amps);

        % Compute Cartesian group means
        meanX = mean(x, 'omitnan');
        meanY = mean(y, 'omitnan');

        % Convert group center back to polar form (group amplitude & phase)
        [meanPhase, meanAmp] = cart2pol(meanX, meanY);

        % Calculate vector-based SEM across subjects
        nSubs = sum(~isnan(x) & ~isnan(y));
        semX = std(x, 'omitnan') / sqrt(nSubs);
        semY = std(y, 'omitnan') / sqrt(nSubs);
        ampSEM = sqrt(semX^2 + semY^2);

        % Signed amplitude based on cosine of group phase
        signedAmp = meanAmp * sign(cos(meanPhase));

        % Phase in degrees, lead/lag status, and time shift in seconds
        [phaseDeg, leadLagStatus, timeSec] = computePhaseMetrics(meanPhase, frequencyHz);

        % Store in summary structure
        summaryData.(dirName).(cName).nSubjects = nSubs;
        summaryData.(dirName).(cName).amplitude = meanAmp;
        summaryData.(dirName).(cName).signedAmplitude = signedAmp;
        summaryData.(dirName).(cName).amplitudeSEM = ampSEM;
        summaryData.(dirName).(cName).phase = meanPhase; % Radians [-pi, pi]
        summaryData.(dirName).(cName).phaseDeg = phaseDeg;
        summaryData.(dirName).(cName).leadLag = leadLagStatus;
        summaryData.(dirName).(cName).timeShiftSec = timeSec;

        fprintf('%-12s | %-8s | %3d | %10.4f | %10.4f | %7.1f°  | %-8s | %8.4fs\n', ...
            dirName, cName, nSubs, meanAmp, ampSEM, phaseDeg, leadLagStatus, timeSec);
    end
end
fprintf('========================================================================================\n\n');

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

function [deg, status, sec] = computePhaseMetrics(p, frequencyHz)
    % Converts phase angle in radians to degrees, determines lead/lag relative to 0,
    % and calculates the absolute time shift in seconds.
    deg = rad2deg(p);
    if p > 0
        status = 'Lag';   % Positive phase angle corresponds to response lag
    elseif p < 0
        status = 'Lead';  % Negative phase angle corresponds to response lead
    else
        status = 'None';
    end
    sec = abs(p) / (2 * pi * frequencyHz);
end
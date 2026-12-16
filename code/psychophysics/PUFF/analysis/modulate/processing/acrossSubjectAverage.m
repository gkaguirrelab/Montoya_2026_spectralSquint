function avgResults = acrossSubjectAverage(results, options)

arguments
    results
    options.stimFreqHz = 1/60
    options.separatePhases = false % If true, keep phases separate instead of flipping phase 1 and combining
end


% Extract the number of subjects, and direction, contrast, and phase labels
% from the results structure
nSubs = length(results);
directionLabels = fieldnames(results{1});
contrastLabels = fieldnames(results{1}.(directionLabels{1}));
phaseLabels = fieldnames(results{1}.(directionLabels{1}).(contrastLabels{1}));
nTrials = size(results{1}.(directionLabels{1}).(contrastLabels{1}).(phaseLabels{1}).palpFissure,1);

for dd = 1:length(directionLabels)
    for cc = 1:length(contrastLabels)
        if ~options.separatePhases
            % Combine anti-phase trials by negating phase 1 and stacking phase 2,
            % then average across trials per subject
            avgVecs = zeros(nSubs, size(results{1}.(directionLabels{dd}).(contrastLabels{cc}).(phaseLabels{1}).palpFissure, 2));
            for ss = 1:nSubs
                vecs = zeros(nTrials*2, size(avgVecs, 2));
                vecs(1:nTrials,:) = -results{ss}.(directionLabels{dd}).(contrastLabels{cc}).(phaseLabels{1}).palpFissure;
                vecs(nTrials+1:nTrials*2,:) = results{ss}.(directionLabels{dd}).(contrastLabels{cc}).(phaseLabels{2}).palpFissure;
                avgVecs(ss,:) = mean(vecs,'omitmissing');
            end
            avgResults.(directionLabels{dd}).(contrastLabels{cc}) = ...
                computeGroupFourierStats(avgVecs, options.stimFreqHz);
        else
            % Process each phase independently under .byPhase.(phaseLabel) without sign flipping
            for pp = 1:length(phaseLabels)
                pLabel = phaseLabels{pp};
                nCols = size(results{1}.(directionLabels{dd}).(contrastLabels{cc}).(pLabel).palpFissure, 2);
                avgVecs = zeros(nSubs, nCols);
                for ss = 1:nSubs
                    pVecs = results{ss}.(directionLabels{dd}).(contrastLabels{cc}).(pLabel).palpFissure;
                    avgVecs(ss,:) = mean(pVecs,'omitmissing');
                end
                avgResults.(directionLabels{dd}).(contrastLabels{cc}).byPhase.(pLabel) = ...
                    computeGroupFourierStats(avgVecs, options.stimFreqHz);
            end
        end
    end
end
end

function stats = computeGroupFourierStats(avgVecs, stimFreqHz)
% Shared helper to fit Fourier components across subjects and summarize amplitude/phase
[bootAmplitude, bootPhase] = fitFourier(avgVecs, 'fitFreqHz', stimFreqHz, 'returnBoots', true);
[x, y] = pol2cart(bootPhase, bootAmplitude);
mu_x = mean(x); mu_y = mean(y);
% Some phase work here to get the positive and negative phase
% values to correspond to the positive and negative directions of
% eye closure response
meanPhase = wrapTo2Pi(atan2(mu_y, mu_x));
d = sqrt((x - mu_x).^2 + (y - mu_y).^2);
semAmplitude = std(d); % The standard deviation of the boot-strap values
% is the standard error of the mean
if meanPhase >= pi/2 && meanPhase < 3*pi/2
    meanAmplitude = -mean(bootAmplitude);
else
    meanAmplitude = mean(bootAmplitude);
end
% Store the data
stats.palpFissure = mean(avgVecs,'omitmissing');
stats.bootAmplitude = bootAmplitude;
stats.bootPhase = bootPhase;
stats.amplitude = meanAmplitude;
stats.amplitudeSEM = semAmplitude;
stats.phase = meanPhase;
end
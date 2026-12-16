function fitResults = obtainFourierResults(results, options)

%% argument block
arguments
    results
    options.fitFreqHz = 1/60
    options.separatePhases = false % If true, fit each phase separately rather than flipping and combining
end

% Load the meanStimPhaseRightEyeRad. This is the phase of the stimulus in
% the recording. We adjust the phase of the response to be relative to this
% value.
meanStimPhaseRightEyeRad = processVideoLags();

% Extract the number of subjects, and direction, contrast, and phase labels
% from the results structure
directionLabels = fieldnames(results{1});
contrastLabels = fieldnames(results{1}.(directionLabels{1}));
phaseLabels = fieldnames(results{1}.(directionLabels{1}).(contrastLabels{1}));
nTrials = size(results{1}.(directionLabels{1}).(contrastLabels{1}).(phaseLabels{1}).palpFissure,1);
nSubs = length(results);

for dd = 1:length(directionLabels)
    for cc = 1:length(contrastLabels)
        for ss = 1:nSubs
            if ~options.separatePhases
                % Combine anti-phase trials by negating phase 1 and stacking phase 2
                nCols = size(results{ss}.(directionLabels{dd}).(contrastLabels{cc}).(phaseLabels{1}).palpFissure, 2);
                vecs = zeros(nTrials*2, nCols);
                vecs(1:nTrials,:) = -results{ss}.(directionLabels{dd}).(contrastLabels{cc}).(phaseLabels{1}).palpFissure;
                vecs(nTrials+1:nTrials*2,:) = results{ss}.(directionLabels{dd}).(contrastLabels{cc}).(phaseLabels{2}).palpFissure;
                s = computeSubjectFourierStats(vecs, options.fitFreqHz, meanStimPhaseRightEyeRad);
                % Store the combined results at the contrast level
                fitResults.(directionLabels{dd}).(contrastLabels{cc}).amplitude(ss) = s.amplitude;
                fitResults.(directionLabels{dd}).(contrastLabels{cc}).phase(ss) = s.phase;
                fitResults.(directionLabels{dd}).(contrastLabels{cc}).amplitudeSEM(ss) = s.amplitudeSEM;
                fitResults.(directionLabels{dd}).(contrastLabels{cc}).bootAmplitude(ss,:) = s.bootAmplitude;
                fitResults.(directionLabels{dd}).(contrastLabels{cc}).bootPhase(ss,:) = s.bootPhase;
            else
                % Fit each phase on its own trials and store under .byPhase.(phaseLabel)
                for pp = 1:length(phaseLabels)
                    pLabel = phaseLabels{pp};
                    vecs = results{ss}.(directionLabels{dd}).(contrastLabels{cc}).(pLabel).palpFissure;
                    s = computeSubjectFourierStats(vecs, options.fitFreqHz, meanStimPhaseRightEyeRad);
                    fitResults.(directionLabels{dd}).(contrastLabels{cc}).byPhase.(pLabel).amplitude(ss) = s.amplitude;
                    fitResults.(directionLabels{dd}).(contrastLabels{cc}).byPhase.(pLabel).phase(ss) = s.phase;
                    fitResults.(directionLabels{dd}).(contrastLabels{cc}).byPhase.(pLabel).amplitudeSEM(ss) = s.amplitudeSEM;
                    fitResults.(directionLabels{dd}).(contrastLabels{cc}).byPhase.(pLabel).bootAmplitude(ss,:) = s.bootAmplitude;
                    fitResults.(directionLabels{dd}).(contrastLabels{cc}).byPhase.(pLabel).bootPhase(ss,:) = s.bootPhase;
                end
            end
        end
    end
end
end

function s = computeSubjectFourierStats(vecs, fitFreqHz, meanStimPhaseRightEyeRad)
% Shared helper to bootstrap Fourier fits, align phase to stimulus timing, and convert to polar mean
% Get a set of boot-strapped amplitude and phase values
[bootAmplitude, bootPhase] = fitFourier(vecs, 'fitFreqHz', fitFreqHz, 'returnBoots', true);
% Adjust for mean stimulus timing
bootPhase = bootPhase - meanStimPhaseRightEyeRad;
% Wrap to 2 pi
bootPhase = wrapTo2Pi(bootPhase);
% Obtain the mean within Cartesian space, then covert back
[x, y] = pol2cart(bootPhase, bootAmplitude);
mu_x = mean(x); mu_y = mean(y);
d = sqrt((x - mu_x).^2 + (y - mu_y).^2);
semAmp = std(d); % The standard deviation of the boot-strap values
% is the standard error of the mean
[mu_phase, mu_amp] = cart2pol(mu_x, mu_y);
s.amplitude = mu_amp;
s.phase = mu_phase;
s.amplitudeSEM = semAmp;
s.bootAmplitude = bootAmplitude;
s.bootPhase = bootPhase;
end
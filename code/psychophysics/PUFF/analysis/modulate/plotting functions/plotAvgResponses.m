function plotAvgResponses(avgResults,options)

arguments
    avgResults
    options.directionColors = {[0 0 0],[0 1 1],[1 0.75 0],[0 0 1]}
    options.contrastLineSpec = {'-',':'}
    options.contrastLineWidth = [2,2]
    options.phaseLineSpec = {'-','--'}
    options.fps = 180;
    options.plotPhasesSeparately = false;
end

directionColors = options.directionColors;

% Extract the number of subjects, and direction, contrast, and phase labels
% from the results structure
directionLabels = fieldnames(avgResults);
contrastLabels = fieldnames(avgResults.(directionLabels{1}));

% Create a bar plot with the mean±SEM across subjects for each direction.
if ~options.plotPhasesSeparately
    for dd = 1:length(directionLabels)
        for cc = 1:length(contrastLabels)
            meanAmp(dd,cc) = avgResults.(directionLabels{dd}).(contrastLabels{cc}).amplitude;
            semAmp(dd,cc) = avgResults.(directionLabels{dd}).(contrastLabels{cc}).amplitudeSEM;
        end
    end
    figure('WindowStyle', 'normal');
    b = bar(meanAmp, 'grouped');
    hold on;
    for ii = 1:size(meanAmp, 2)
        b(ii).FaceColor = 'flat';
        b(ii).EdgeColor = 'none';
        x_coords = b(ii).XEndPoints;
        for jj = 1:size(meanAmp, 1) % Loop through direction rows
            b(ii).CData(jj,:) = directionColors{jj};
            if ii == 1
                b(ii).FaceAlpha = 0.75;
            else
                b(ii).FaceAlpha = 0.25;
            end
            errorbar(x_coords, meanAmp(:,ii), semAmp(:,ii),...
                'Color', [0.5 0.5 0.5], ...     % Set color to grey
                'LineStyle', 'none', ...  % Remove connecting lines
                'LineWidth', 3, ...     % Adjust thickness
                'CapSize', 0);            % Removes the horizontal caps
        end
    end
    set(gca, 'XTickLabel', directionLabels);
    ylim([-0.1, 0.2])
    xlabel('Direction');
    ylabel('Proportion ∆ eye closure');
    title('Across subject average response');
    legend(contrastLabels, 'Location', 'northeast');
    grid off;
    box off
    hold off;
else
    % Group bars by direction, with separate bars for each contrast x phase combination
    phaseLabels = fieldnames(avgResults.(directionLabels{1}).(contrastLabels{1}).byPhase);
    nContrasts = length(contrastLabels);
    nPhases = length(phaseLabels);
    nCols = nContrasts * nPhases;
    meanAmp = zeros(length(directionLabels), nCols);
    semAmp = zeros(length(directionLabels), nCols);
    barNames = cell(1, nCols);

    colIdx = 0;
    for cc = 1:nContrasts
        for pp = 1:nPhases
            colIdx = colIdx + 1;
            pLabel = phaseLabels{pp};
            barNames{colIdx} = sprintf('%s - %s', contrastLabels{cc}, pLabel);
            for dd = 1:length(directionLabels)
                pStruct = avgResults.(directionLabels{dd}).(contrastLabels{cc}).byPhase.(pLabel);
                meanAmp(dd, colIdx) = pStruct.amplitude;
                semAmp(dd, colIdx) = pStruct.amplitudeSEM;
            end
        end
    end

    figure('WindowStyle', 'normal');
    b = bar(meanAmp, 'grouped');
    hold on;
    for ii = 1:size(meanAmp, 2)
        b(ii).FaceColor = 'flat';
        b(ii).EdgeColor = 'none';
        x_coords = b(ii).XEndPoints;
        for jj = 1:size(meanAmp, 1)
            b(ii).CData(jj,:) = directionColors{jj};
            b(ii).FaceAlpha = max(0.25, 0.85 - 0.25*(ii-1));
            errorbar(x_coords, meanAmp(:,ii), semAmp(:,ii),...
                'Color', [0.5 0.5 0.5], ...
                'LineStyle', 'none', ...
                'LineWidth', 3, ...
                'CapSize', 0);
        end
    end
    set(gca, 'XTickLabel', directionLabels);
    ylim([-0.1, 0.2])
    xlabel('Direction');
    ylabel('Proportion ∆ eye closure');
    title('Across subject average response (by phase)');
    legend(barNames, 'Location', 'northeast');
    grid off;
    box off
    hold off;
end


% Make a summary time-series figure
figure('WindowStyle', 'normal');
nDirs = length(directionLabels);

if ~options.plotPhasesSeparately
    tiledlayout(1, nDirs, "TileSpacing", "tight")
    refTrace = avgResults.(directionLabels{1}).(contrastLabels{1}).palpFissure;
    t = 0:1/options.fps:(length(refTrace)-1)/options.fps;

    for dd = 1:nDirs
        nexttile(dd)
        plot(t, zeros(size(t)), '--k');
        hold on
        for cc = 1:length(contrastLabels)
            mu = avgResults.(directionLabels{dd}).(contrastLabels{cc}).palpFissure;
            [~, ~, yFit] = fitFourier(mu, 'fitFreqHz', 1/60);
            plot(t, yFit, '-', 'Color', directionColors{dd}, 'LineWidth', options.contrastLineWidth(cc)*2);
            plot(t, mu, options.contrastLineSpec{cc}, 'Color', directionColors{dd}, 'LineWidth', options.contrastLineWidth(cc));
        end
        axis square
        xlabel('Time [secs]');
        box off
        a = gca();
        a.TickDir = 'out';
        ylim([-0.2 0.2]);
        if dd == 1
            ylabel('Proportion ∆ eye closure');
            a.YTick = [-0.2,-0.1,0,0.1,0.2];
        else
            a.YAxis.Visible = 'off';
        end
        title(directionLabels{dd});
    end
else
    % 2 rows: top row = phase 1 (e.g. 0 / OnOff), bottom row = phase 2 (e.g. pi / OffOn)
    phaseLabels = fieldnames(avgResults.(directionLabels{1}).(contrastLabels{1}).byPhase);
    nPhases = length(phaseLabels);
    tiledlayout(nPhases, nDirs, "TileSpacing", "tight")

    refTrace = avgResults.(directionLabels{1}).(contrastLabels{1}).byPhase.(phaseLabels{1}).palpFissure;
    t = 0:1/options.fps:(length(refTrace)-1)/options.fps;

    for pp = 1:nPhases
        pLabel = phaseLabels{pp};
        for dd = 1:nDirs
            % Linear tile index across rows (phase pp) and columns (direction dd)
            tileIdx = (pp - 1) * nDirs + dd;
            nexttile(tileIdx)
            plot(t, zeros(size(t)), '--k');
            hold on
            for cc = 1:length(contrastLabels)
                mu = avgResults.(directionLabels{dd}).(contrastLabels{cc}).byPhase.(pLabel).palpFissure;
                [~, ~, yFit] = fitFourier(mu, 'fitFreqHz', 1/60);
                plot(t, yFit, '-', 'Color', directionColors{dd}, 'LineWidth', options.contrastLineWidth(cc)*2);
                plot(t, mu, options.contrastLineSpec{cc}, 'Color', directionColors{dd}, 'LineWidth', options.contrastLineWidth(cc));
            end
            axis square
            box off
            a = gca();
            a.TickDir = 'out';
            ylim([-0.2 0.2]);

            % Label left column y-axis and bottom row x-axis cleanly
            if dd == 1
                ylabel(sprintf('%s\nProportion ∆ eye closure', pLabel));
                a.YTick = [-0.2,-0.1,0,0.1,0.2];
            else
                a.YAxis.Visible = 'off';
            end

            if pp == nPhases
                xlabel('Time [secs]');
            else
                a.XAxis.Visible = 'off';
            end

            if pp == 1
                title(directionLabels{dd});
            end
        end
    end
end
end
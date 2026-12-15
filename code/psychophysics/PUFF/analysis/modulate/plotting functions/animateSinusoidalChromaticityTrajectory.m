function gifPath = animateSinusoidalChromaticityTrajectory(modResult, gifPath, modContrast, nSteps, frameDelay)
% animateSinusoidalChromaticityTrajectory Exports an animated GIF with a dot
% smoothly traveling along the xy chromaticity trajectory across a sinusoidal
% modulation cycle.

    if nargin < 2 || isempty(gifPath)
        gifPath = 'sinusoidal_chromaticity_trajectory.gif';
    end
    if nargin < 3 || isempty(modContrast)
        modContrast = 1.0;
    end
    if nargin < 4 || isempty(nSteps)
        nSteps = 90;
    end
    if nargin < 5 || isempty(frameDelay)
        frameDelay = 0.04;
    end

    % Extract elements from modResult
    whichDirection = modResult.meta.whichDirection;
    wavelengthsNm = modResult.wavelengthsNm;
    positiveModulationSPD = modResult.positiveModulationSPD;
    negativeModulationSPD = modResult.negativeModulationSPD;
    backgroundSPD = modResult.backgroundSPD;
    contrastReceptorsBipolar = modResult.contrastReceptorsBipolar;
    whichReceptorsToTarget = modResult.meta.whichReceptorsToTarget;

    % Load and spline XYZ fundamentals
    load('T_xyz1931.mat', 'T_xyz1931', 'S_xyz1931');
    S = WlsToS(wavelengthsNm);
    T_xyz = SplineCmf(S_xyz1931, 683 * T_xyz1931, S);

    % Endpoints matching plotModResult
    bg_photopicLuminanceCdM2_Y = T_xyz(2, :) * backgroundSPD;
    bg_chromaticity_xy     = (T_xyz(1:2, :) * backgroundSPD / sum(T_xyz * backgroundSPD));
    modPos_chromaticity_xy = (T_xyz(1:2, :) * modContrast * positiveModulationSPD / sum(T_xyz * modContrast * positiveModulationSPD));
    modNeg_chromaticity_xy = (T_xyz(1:2, :) * modContrast * negativeModulationSPD / sum(T_xyz * modContrast * negativeModulationSPD));

    % Smooth sinusoidal cycle [0, 2*pi) blending continuously through backgroundSPD
    theta = linspace(0, 2*pi, nSteps + 1);
    theta(end) = [];
    sinWave = sin(theta);
    traj_xy = nan(2, numel(theta));

    posDelta = modContrast * (positiveModulationSPD(:) - backgroundSPD(:));
    negDelta = modContrast * (negativeModulationSPD(:) - backgroundSPD(:));

    for idx = 1:numel(theta)
        w = sinWave(idx);
        if w >= 0
            stepSPD = backgroundSPD(:) + w * posDelta;
        else
            stepSPD = backgroundSPD(:) + (-w) * negDelta;
        end
        traj_xy(:, idx) = (T_xyz(1:2, :) * stepSPD / sum(T_xyz * stepSPD));
    end

    % Create figure and draw chromaticity diagram
    photoContrast = contrastReceptorsBipolar(whichReceptorsToTarget(1)) * modContrast;
    figName = sprintf([modResult.meta.photoreceptors(1).species ' ' whichDirection ...
        ': xy trajectory GIF (contrast = %2.2f, mod contrast = %2.1f)'], ...
        photoContrast, modContrast);
    figHandle = figure('Color', 'w', 'Name', figName);

    plotChromaticity;
    hold on

    % Full trajectory path + traveling dot
    hGuide = plot(traj_xy(1, :), traj_xy(2, :), '-', 'Color', [0.2 0.2 0.2], 'LineWidth', 1.5);

    % Static markers: Background = grey, Max = red, Min = green
    hBg  = plot(bg_chromaticity_xy(1), bg_chromaticity_xy(2), 'o', ...
        'MarkerEdgeColor', 'w', 'MarkerFaceColor', [0.5 0.5 0.5], 'LineWidth', 2, 'MarkerSize', 10);
    hMax = plot(modPos_chromaticity_xy(1), modPos_chromaticity_xy(2), 'o', ...
        'MarkerEdgeColor', 'w', 'MarkerFaceColor', 'r', 'LineWidth', 2, 'MarkerSize', 10);
    hMin = plot(modNeg_chromaticity_xy(1), modNeg_chromaticity_xy(2), 'o', ...
        'MarkerEdgeColor', 'w', 'MarkerFaceColor', 'g', 'LineWidth', 2, 'MarkerSize', 10);

    % Traveling current-phase dot
    hCurr = plot(traj_xy(1, 1), traj_xy(2, 1), 'o', ...
        'MarkerFaceColor', 'w', 'MarkerEdgeColor', 'k', 'LineWidth', 2, 'MarkerSize', 8);

    text(bg_chromaticity_xy(1), bg_chromaticity_xy(2) + 0.1, ...
        sprintf('[%2.2f, %2.2f]', bg_chromaticity_xy(1:2)));

    xlabel('x chromaticity');
    ylabel('y chromaticity');
    title(sprintf('Luminance %2.1f cd/m^2 | sin(\\theta) = %+0.2f', ...
        bg_photopicLuminanceCdM2_Y, sinWave(1)));
    legend([hGuide, hBg, hMax, hMin], {'Trajectory', 'Background', 'Max (+1)', 'Min (-1)'}, ...
        'Location', 'best');
    axis square
    drawnow;

    nFrames = numel(theta);

    for idx = 1:nFrames
        set(hCurr, 'XData', traj_xy(1, idx), 'YData', traj_xy(2, idx));
        title(sprintf('Luminance %2.1f cd/m^2 | sin(\\theta) = %+0.2f', ...
            bg_photopicLuminanceCdM2_Y, sinWave(idx)));
        drawnow limitrate

        frame = getframe(figHandle);
        [imInd, cm] = rgb2ind(frame2im(frame), 256);

        if idx == 1
            imwrite(imInd, cm, gifPath, 'gif', 'LoopCount', inf, 'DelayTime', frameDelay);
        else
            imwrite(imInd, cm, gifPath, 'gif', 'WriteMode', 'append', 'DelayTime', frameDelay);
        end
    end

    hold off
end
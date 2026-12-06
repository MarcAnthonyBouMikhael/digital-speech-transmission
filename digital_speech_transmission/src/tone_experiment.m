function d = tone_experiment()
% TONE_EXPERIMENT  Demonstrate the sampling theorem with a 500 Hz cosine.
%
% Output:
%   d - Original tone, sample times, sample values, reconstructed
%       signals and MSE for the below- and above-Nyquist cases.

    % 1. Generate the original cosine and select the sampling rates

    % The Nyquist rate is twice the tone frequency. The reference grid
    % covers ten full periods and omits the duplicate endpoint.
    d.f0 = 500;
    d.fN = 2 * d.f0;
    d.fs = [0.5, 2] * d.fN;

    d.t = (0:319) / 16000;
    d.x = cos(2 * pi * d.f0 * d.t);

    % 2. Sample and reconstruct the tone at both rates

    % Compare the reconstructed signals with the same original waveform.
    % The 500 Hz case aliases to DC, while 2 kHz correctly captures the tone.
    d.mse = zeros(1, 2);

    for i = 1:2
        [d.ts{i}, d.xs{i}] = sample(d.t, d.x, d.fs(i));
        d.xr{i} = reconstruct(d.t, d.xs{i}, d.fs(i));
        d.mse(i) = mean((d.x - d.xr{i}).^2);
    end

    % 3. Verify the expected sampling errors

    % Every undersampled value is 1, giving an MSE of 1.5. The properly
    % sampled cosine should be reconstructed to numerical precision.
    assert(abs(d.mse(1) - 1.5) < 1e-12 && d.mse(2) < 1e-24);

end

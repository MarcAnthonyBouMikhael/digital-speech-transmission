function v = prepare_speech(wavPath)
% PREPARE_SPEECH  Create the reference waveform and 8 kHz source samples.
%
% Input:
%   wavPath - Path to a mono or stereo WAV recording.
%
% Output:
%   v       - Structure containing the 16 kHz reference waveform, the
%             8 kHz samples, time vectors, bandwidth and sampling errors.

    % 1. Load and prepare the recorded speech

    [audio, fs] = audioread(wavPath);

    % Measure the recording on its native grid before any rate changes.
    % For the group recording, the WAV holds the original decoded samples.
    v.inputFs = fs;
    v.inputSamples = size(audio, 1);
    v.inputChannels = size(audio, 2);

    if fs < 8000 || size(audio, 1) < 0.05 * fs
        error('prepare_speech:Input', 'Use a recording of at least 50 ms at 8 kHz or higher.');
    end

    % Average the audio channels to obtain a single mono signal.
    x = mean(audio, 2).';

    % Trim to a duration containing whole sample counts at both the
    % original rate and 8 kHz. Remove the DC component from the record.
    unit = fs / gcd(fs, 8000);
    n = floor(numel(x) / unit) * unit;
    v.usedInputSamples = n;
    x = x(1:n) - mean(x(1:n));

    % 2. Taper the edges of the finite record

    % A 20 ms cosine taper at both ends reduces boundary discontinuities
    % when the FFT and reconstruction treat the waveform as periodic.
    rampN = min(round(0.020 * fs), floor(n / 2));
    taper = (1 - cos(pi * (0:rampN-1) / (rampN-1))) / 2;

    x(1:rampN) = x(1:rampN) .* taper;
    x(end-rampN+1:end) = x(end-rampN+1:end) .* fliplr(taper);

    % 3. Analyze the spectrum and select the voice bandwidth

    % The DFT gives the frequency bins of the recorded signal. Fold
    % negative-frequency bin indices to obtain their absolute frequencies.
    X = fft(x);
    bin = 0:n-1;
    absHz = min(bin, n-bin) * fs / n;

    % Keep frequencies up to 3.4 kHz, leaving a guard band below the
    % 4 kHz Nyquist frequency of the planned 8 kHz sampling rate.
    v.cutoff = 3400;
    keep = absHz <= v.cutoff;
    power = abs(X).^2;

    if ~any(power)
        error('prepare_speech:Silence', 'The recording contains no varying signal.');
    end

    v.retained = sum(power(keep)) / sum(power);

    % For a real waveform, one-sided energy doubles the conjugate pairs.
    % DC and the even-length Nyquist bin each occur only once.
    one = 1:floor(n / 2) + 1;
    e = power(one);
    e(2:end) = 2 * e(2:end);

    if mod(n, 2) == 0
        e(end) = e(end) / 2;
    end

    % Find the frequency below which 99% of the original energy lies.
    v.rawHz = (one - 1) * fs / n;
    v.cumulative = cumsum(e) / sum(e);
    v.f99 = v.rawHz(find(v.cumulative >= 0.99, 1));

    % 4. Apply the anti-aliasing filter

    % Set the unwanted DFT coefficients to zero and return to the time
    % domain. The resulting reference is band-limited to 3.4 kHz.
    filtered = real(ifft(X .* keep));

    v.fsRef = 16000;
    v.fs = 8000;
    count16 = round(n * v.fsRef / fs);

    % The low-pass filter has already removed frequencies above 3.4 kHz.
    % Fourier resampling puts the recording on the 16 kHz reference grid.
    % For the group recording, this converts 48 kHz to 16 kHz.
    if fs ~= v.fsRef
        filtered = real(interpft(filtered, count16));
    end

    % Use a common peak amplitude of 0.9 for the reference and all tests.
    peak = max(abs(filtered));

    if peak <= eps
        error('prepare_speech:Band', 'No usable energy below 3.4 kHz.');
    end

    v.ref = 0.9 * filtered / peak;
    v.t = (0:count16-1) / v.fsRef;

    % 5. Sample and check ideal reconstruction

    % Sampling the band-limited waveform at 8 kHz satisfies the sampling
    % theorem. Reconstruct at 16 kHz and measure the numerical error.
    [v.ts, v.x] = sample(v.t, v.ref, v.fs);
    v.ideal = reconstruct(v.t, v.x, v.fs);

    v.maxError = max(abs(v.ref - v.ideal));
    v.rmse = sqrt(mean((v.ref - v.ideal).^2));

end

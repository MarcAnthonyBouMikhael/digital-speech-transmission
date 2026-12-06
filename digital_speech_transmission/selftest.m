function checks = selftest()
% SELFTEST  Check the sampling, source coding, modem and complete speech link.
%
% Each test checks a known property or
% expected result. An assertion stops execution if the property fails.
%
% Output:
%   checks - Descriptions of successfully completed test groups.

    % 1. Initialize the deterministic tests

    root = fileparts(mfilename('fullpath'));
    addpath(fullfile(root, 'src'));

    old = rng;
    restore = onCleanup(@() rng(old));

    rng(1442, 'twister');
    checks = {};

    % 2. Test the sampling grid, interpolation and aliasing

    % Use a nonzero start time to check that the sampling functions
    % correctly anchor the time grid at its first input time.
    t = 2 + (0:159) / 16000;
    xt = cos(2*pi*500*(t-2));

    [lo, xlo] = sample(t, xt, 500);
    [hi, xhi] = sample(t, xt, 2000);

    % Sampling at 500 Hz gives five values equal to 1. Sampling at
    % 2 kHz gives twenty values and permits exact cosine reconstruction.
    assert(numel(lo) == 5 && numel(hi) == 20 && all(abs(xlo-1) < 1e-12));
    assert(max(abs(reconstruct(t, xlo, 500)-1)) < 1e-10);
    assert(max(abs(reconstruct(t, xhi, 2000)-xt)) < 1e-10);

    % A linear function must be sampled exactly between tabulated values.
    [ts, xs] = sample([4, 4.3, 5], [8, 8.6, 10], 4);
    assert(max(abs(xs-2*ts)) < 1e-12 && numel(ts) == 5);

    checks{end+1} = 'Sampling grid, nonzero origin, interpolation and tone alias';

    % 3. Test the periodic reconstruction kernel

    % The nonuniform grid forces direct evaluation of the periodic sinc
    % kernel. Test both odd and even numbers of input samples.
    for n = [9, 10]
        u = [0, 0.23, 0.81, 1.65, 2, 3.44, 5.91, 7.2];
        source = cos(2*pi*2*(0:n-1)/n);
        xr = reconstruct(3+u/90, source, 90);
        assert(max(abs(xr-cos(2*pi*2*u/n))) < 1e-11);
    end

    % Alternating +1 and -1 samples represent the Nyquist-frequency
    % cosine when the even-length Nyquist bin is split symmetrically.
    u = [0, .35, 1.5, 2.7, 4];
    xr = reconstruct(u, (-1).^(0:7), 1);
    assert(max(abs(xr-cos(pi*u))) < 1e-12);

    checks{end+1} = 'Odd/even record reconstruction and even Nyquist-bin convention';

    % 4. Test scalar quantization

    % Check the exact midpoint levels, upper-cell decision at ties,
    % saturation outside the thresholds and preservation of column shape.
    q = uniform_quantizer([-1, -.5, 0, .5, 1], 4);
    assert(isequal(q.values, [-.75, -.25, .25, .75, .75]) && q.mse == 1/16);
    assert(isequal(quan([-2; 0; 2], 0, [-.5, .5]), [-.5; .5; .5]));

    checks{end+1} = 'Quantizer endpoints, threshold ties, shape, saturation and MSE';

    % 5. Test source coding and lossless decoding

    % This small distribution has known optimal Huffman lengths.
    idx = [1 1 2 1 3 4 1 2];
    model = huffman_model([4, 2, 1, 1]);
    assert(isequal(model.lengths, [1 2 3 3]));

    % A prefix-free code cannot contain a codeword equal to the beginning
    % of a different codeword. Check this property for every word pair.
    for j = 1:4
        for k = 1:4
            if j ~= k && model.lengths(j) <= model.lengths(k)
                assert(~isequal(model.words{j}, model.words{k}(1:model.lengths(j))));
            end
        end
    end

    % Decode both noiseless payloads and verify the Huffman bit count.
    for method = {'fixed', 'huffman'}
        [b, m] = source_encode(idx, 4, method{1}, 3, model);
        [rec, loss] = source_decode(b, m);

        assert(isequal(rec, idx) && ~any(loss));

        if strcmp(method{1}, 'huffman')
            assert(numel(b) == 14);
        end
    end

    checks{end+1} = 'Fixed and Huffman round trips, prefix property and known optimal length';

    % 6. Test source-decoding error handling

    % Corrupt a singleton Huffman word and verify only its frame is erased.
    [b, m] = source_encode([1 1 1 1 1], 4, 'huffman', 3);
    b(1) = ~b(1);
    [i, e] = source_decode(b, m);

    assert(isequal(i, [0 0 0 1 1]) && isequal(e, [true false]));

    % For three levels, the two-bit label 11 is unused. Inject this
    % invalid label and check that the following frame is still decoded.
    [b, m] = source_encode([1 2 3 1], 3, 'fixed', 2);
    b(1:2) = true;
    [i, e] = source_decode(b, m);

    assert(isequal(i, [0 0 3 1]) && isequal(e, [true false]));

    % A malformed variable-length word must not desynchronize the
    % decoding of the following frame.
    [b, m] = source_encode([1 1 2 3], 3, 'huffman', 2);
    b(1) = ~b(1);
    [i, e] = source_decode(b, m);

    assert(e(1) && ~e(2) && isequal(i(3:4), [2 3]));

    checks{end+1} = 'Singleton code, unused fixed labels and localized malformed Huffman frames';

    % 7. Test constellation mapping and coherent reception

    % Verify all four QPSK labels and the normalization to unit energy.
    [s, k] = psk_modulate([0 0 0 1 1 1 1 0], 'QPSK');

    assert(k == 2 && max(abs(s-[1+1i, 1-1i, -1-1i, -1+1i]/sqrt(2))) < eps);
    assert(all(abs(abs(s).^2-1) < 1e-14));

    % This odd-length payload tests QPSK padding. With zero noise and
    % perfect channel knowledge, even a random Rayleigh phase is removed.
    bits = logical([0 1 0 0 1 1 0]);

    for modName = {'BPSK', 'QPSK'}
        for channel = {'AWGN', 'Rayleigh'}
            assert(isequal(bits, transmit_bits(bits, modName{1}, channel{1}, Inf)));
        end
    end

    checks{end+1} = 'Gray labels, symbol energy, odd payload and noiseless random-phase recovery';

    % 8. Compare against MATLAB Communications Toolbox when available

    % The optional check compares every symbol with the built-in PSK
    % functions. For a pi/4 rotation, Gray pairs 00,01,11,10 correspond
    % to binary phase indices 0,3,2,1 in that order.
    if ~exist('OCTAVE_VERSION', 'builtin') && exist('pskmod', 'file') && ...
            exist('pskdemod', 'file') && license('test', 'Communication_Toolbox')

        phaseIndex = [0 3 2 1];
        assert(max(abs(pskmod(phaseIndex, 4, pi/4, 'bin')-s)) < 1e-12);
        assert(isequal(pskdemod(s, 4, pi/4, 'bin'), phaseIndex));

        b = [0 1];
        sb = psk_modulate(b, 'BPSK');
        assert(max(abs(pskmod(b, 2, 0, 'bin')-sb)) < 1e-12);
        assert(isequal(pskdemod(sb, 2, 0, 'bin'), b));

        checks{end+1} = 'MathWorks pskmod/pskdemod reference constellations';
    end

    % 9. Test the full speech transmission chain

    % Read the recording header independently. The full group recording
    % must cover the same duration on the native, 16 kHz and 8 kHz grids.
    wavPath = fullfile(root, 'audio', 'EECE442_Audio.wav');
    info = audioinfo(wavPath);
    v = prepare_speech(wavPath);

    assert(v.inputFs == info.SampleRate && v.inputChannels == info.NumChannels);
    assert(v.usedInputSamples == info.TotalSamples && v.inputSamples == info.TotalSamples);
    assert(numel(v.x) * info.SampleRate == info.TotalSamples * v.fs);
    assert(numel(v.ref) * info.SampleRate == info.TotalSamples * v.fsRef);

    % The one-sided energy up to the cutoff must equal the independently
    % calculated two-sided retained fraction; sampling must be reversible.
    cutoffBin = find(v.rawHz <= v.cutoff, 1, 'last');
    assert(v.cutoff < v.fs / 2 && v.retained > 0 && v.retained <= 1 + eps);
    assert(abs(v.cumulative(cutoffBin) - v.retained) < 1e-10);
    assert(v.maxError < 1e-10);

    lastMSE = Inf;

    for M = [2, 4, 16, 256]

        % Higher quantizer resolution should reduce distortion for
        % this recording. Every sample error must be within half a step.
        q = uniform_quantizer(v.x, M);
        assert(q.mse < lastMSE && max(abs(q.values-v.x)) <= q.delta/2+1e-12);

        % The mean Huffman word length must be at least the entropy,
        % less than entropy plus one and no greater than the fixed rate.
        model = huffman_model(q.counts);
        L = sum(q.prob .* model.lengths);
        assert(L >= q.entropy-1e-12 && L < q.entropy+1 && L <= ceil(log2(M))+1e-12);

        % Send the Huffman payload through noiseless Rayleigh fading.
        % Perfect compensation must recover every bit and source symbol;
        % the remaining waveform MSE must equal the quantizer MSE.
        [b, m] = source_encode(q.index, M, 'huffman', 160, model);
        a = speech_trial(v, q, b, m, 'QPSK', 'Rayleigh', Inf);

        assert(a.symbolErrors == 0 && a.bitErrors == 0 && a.erasedFrames == 0 && abs(a.mse-q.mse) < 1e-14);
        lastMSE = q.mse;
    end

    checks{end+1} = 'Full speech chain, monotonic distortion, entropy bounds and noise-free equality';

    % 10. Summarize the completed checks

    fprintf('Passed %d deterministic test groups.\n', numel(checks));

end

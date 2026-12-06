function a = speech_trial(v, q, bits, meta, modulation, channel, ebn0dB)
% SPEECH_TRIAL  Execute one complete digital speech-transmission trial.
%
% Inputs:
%   v, q       - Prepared speech and the quantizer used at the transmitter.
%   bits, meta - Encoded payload and the shared source-coding information.
%   modulation, channel, ebn0dB - Transmission settings.
%
% Output:
%   a          - Recovered samples, reconstructed waveform and error metrics.

    % 1. Transmit the encoded speech bits

    % The communication link performs modulation, channel simulation,
    % channel compensation and demodulation.
    rx = transmit_bits(bits, modulation, channel, ebn0dB);

    % 2. Decode the source symbols and reconstruct the waveform

    [index, erased] = source_decode(rx, meta);

    % Replace each valid symbol by its quantization level. Indices of
    % zero mark erased samples, which remain zero to insert silence.
    a.x = zeros(size(index));
    valid = index > 0;
    a.x(valid) = q.levels(index(valid));

    % Recover a continuous-time approximation on the 16 kHz audio grid.
    a.wave = reconstruct(v.t, a.x, v.fs);

    % 3. Measure bit errors, symbol errors and speech distortion

    % BER = number of incorrect bits / number of transmitted payload bits.
    a.bitErrors = nnz(rx ~= bits);
    a.nbits = numel(bits);
    a.ber = a.bitErrors / a.nbits;

    % Count errors in the recovered quantization indices and frames.
    a.symbolErrors = nnz(index ~= q.index);
    a.erasedFrames = nnz(erased);
    a.frames = numel(erased);

    % Calculate error power and SNR on the original 8 kHz sample grid.
    % Waveform SNR is 10*log10(signal power / error power).
    a.mse = mean((a.x - v.x).^2);
    a.snr = 10 * log10(mean(v.x.^2) / a.mse);

end

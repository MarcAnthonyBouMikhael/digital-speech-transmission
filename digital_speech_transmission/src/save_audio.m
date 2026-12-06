function save_audio(path, wave, fs)
% SAVE_AUDIO  Write a reconstructed signal as a 16-bit PCM WAV file.
%
% Inputs:
%   path - Destination filename.
%   wave - Reconstructed audio waveform.
%   fs   - Audio sampling frequency, in Hz.

    % Use a common gain for every listening clip so that differences
    % in perceived volume and noise can be compared fairly.
    playbackGain = 0.5;

    % Reserve headroom for interpolation peaks and check that exporting
    % the scaled waveform will not saturate the WAV amplitude range.
    if max(abs(playbackGain * wave)) > 1
        error('save_audio:Clipping', 'Common playback gain would clip this waveform.');
    end

    % audiowrite expects a column for mono audio. Store 16-bit samples.
    audiowrite(path, playbackGain*wave(:), fs, 'BitsPerSample', 16);

end

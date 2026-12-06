# Digital Speech Transmission

An end-to-end MATLAB simulation developed for **EECE 442 – Communication Systems** at the American University of Beirut. The project digitizes recorded speech, compares fixed-length and Huffman source coding, and transmits the encoded bits using BPSK or QPSK over AWGN and Rayleigh fading channels. The receiver recovers the audio and measures bit error rate (BER).

## Run in MATLAB

Download or clone this repository, then open the repository root as your current folder in MATLAB. Run:

```matlab
cd('digital_speech_transmission')
selftest
run_project('my_results')
```

`selftest` checks the sampling, quantization, source coding, and modem functions. `run_project` regenerates the experiments and saves the plots, CSV tables, and WAV files to `my_results/`.

Run `link_app` from the same folder to try an interactive speech link. You can change the modulation, channel, signal-to-noise ratio, quantizer resolution, and source coding method.

## Selected results

- At an Eb/N0 of 6 dB, simulated QPSK BER was **0.238% over AWGN** and **5.32% over Rayleigh fading**, measured over one million bits per channel.
- With 16 quantization levels, Huffman coding reduced the speech payload from **139,264 bits to 67,817 bits**, a **51.3% reduction** compared with fixed-length coding.

![Simulated and theoretical bit error rates for BPSK and QPSK over AWGN and Rayleigh fading channels](digital_speech_transmission/results/figures/ber.png)

[More figures](digital_speech_transmission/results/figures) · [Recovered speech samples](digital_speech_transmission/results/audio) · [MATLAB results and verification](digital_speech_transmission/results/matlab_run)

## Authors

Marc Anthony Bou Mikhael and Victor Abou Rjeily

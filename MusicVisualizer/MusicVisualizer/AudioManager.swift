import Foundation
import AVFoundation
import Combine
import Accelerate

class AudioManager: ObservableObject {
    private let engine = AVAudioEngine()
    
    // Instead of one volume, we now publish an array: [Bass, Mids, Treble]
    @Published var frequencyBands: [Float] = [0.0, 0.0, 0.0]
    
    // FFT Setup Variables
    private var fftSetup: FFTSetup?
    private let log2n = vDSP_Length(log2(Float(1024)))
    
    init() {
        // We have to initialize the FFT math engine when the class is created
        fftSetup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))
    }
    
    deinit {
        // This cleans up the memory when we are done
        if let setup = fftSetup {
            vDSP_destroy_fftsetup(setup)
        }
    }
    
    func requestPermissionAndStart() {
        AVCaptureDevice.requestAccess(for: .audio) { granted in
            DispatchQueue.main.async {
                if granted {
                    self.startListening()
                } else {
                    print("Microphone permission was denied by the user.")
                }
            }
        }
    }
    
    private func startListening() {
        let inputNode = engine.inputNode
        let hardwareFormat = inputNode.outputFormat(forBus: 0)
        
        let format: AVAudioFormat
        if hardwareFormat.channelCount == 0 || hardwareFormat.sampleRate == 0 {
            format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        } else {
            format = hardwareFormat
        }
        
        inputNode.removeTap(onBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, time in
            guard let channelData = buffer.floatChannelData?[0] else { return }
            let frameCount = buffer.frameLength
            
            // 1. Prepare complex arrays for the FFT math
            let halfSize = Int(frameCount / 2)
            var realP = [Float](repeating: 0, count: halfSize)
            var imagP = [Float](repeating: 0, count: halfSize)
            var magnitudes = [Float](repeating: 0, count: halfSize)
            
            // 2. Perform the FFT
            realP.withUnsafeMutableBufferPointer { realPtr in
                imagP.withUnsafeMutableBufferPointer { imagPtr in
                    var splitComplex = DSPSplitComplex(realp: realPtr.baseAddress!, imagp: imagPtr.baseAddress!)
                    
                    channelData.withMemoryRebound(to: DSPComplex.self, capacity: halfSize) { complexData in
                        vDSP_ctoz(complexData, 2, &splitComplex, 1, vDSP_Length(halfSize))
                    }
                    
                    vDSP_fft_zrip(self.fftSetup!, &splitComplex, 1, self.log2n, FFTDirection(FFT_FORWARD))
                    vDSP_zvmags(&splitComplex, 1, &magnitudes, 1, vDSP_Length(halfSize))
                }
            }
            
            // 3. Group the sorted bins into Bass, Mids, and Treble
            let bass = self.average(magnitudes[1...5])
            let mids = self.average(magnitudes[6...46])
            let treble = self.average(magnitudes[47...255])
            
            // 4. Scale the massive math numbers down to UI-friendly sizes (0.0 to ~2.0)
            // Treble naturally has less energy, so we divide it by a smaller number
            let visualBass = min(max(sqrt(bass) / 512.0, 0), 2.0)
            let visualMids = min(max(sqrt(mids) / 256.0, 0), 2.0)
            let visualTreble = min(max(sqrt(treble) / 128.0, 0), 2.0)
            
            // 5. Send the separated bands to the screen
            DispatchQueue.main.async {
                self.frequencyBands = [visualBass, visualMids, visualTreble]
            }
        }
        
        engine.prepare()
        do { try engine.start() } catch { print("Failed to start engine") }
    }
    
    // A quick helper function to find the average of an array slice
    private func average(_ slice: ArraySlice<Float>) -> Float {
        return slice.reduce(0, +) / Float(slice.count)
    }
}

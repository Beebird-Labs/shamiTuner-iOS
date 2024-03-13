/*
 * Copyright (c) 2016 Chris Stoffel
 *
 */

import AudioKit
import SoundpipeAudioKit
import AudioToolbox
import Foundation
import AudioKitEX
import Tonic

protocol TunerDelegate {
    func tunerUpdated(frequency: Double, note: Note, distance: Double, amplitude: Double)
}

struct TunerData {
    var pitch: Float = 0.0
    var amplitude: Float = 0.0
    var frequency: Float = 0.0
    var noteNameWithSharps = "-"
    var noteNameWithFlats = "-"
}

class Tuner: NSObject {
    static let shared = Tuner()
    var delegate: TunerDelegate?
    //
    var engine: AudioEngine!
    //
    var tracker: PitchTap!
    var lastUpdateTime = Date.distantPast
    var timer: Timer?
    
    override init() {
        #if targetEnvironment(simulator)
        super.init()
        return
        #endif

        engine = AudioEngine()
        guard let input = engine.input else { fatalError() }
        
        let tappableNodeA = Fader(input)
        let tappableNodeB = Fader(tappableNodeA)
        let tappableNodeC = Fader(tappableNodeB)
        let silence = Fader(tappableNodeC, gain: 0)
        engine.output = silence
        super.init()
        
        tracker = PitchTap(input) { pitch, amp in
            DispatchQueue.main.async {
                self.update(pitch[0], amp[0])
            }
        }
        start()
    }

    func start() {
        #if targetEnvironment(simulator)
        return
        #endif

        do {
            try engine.start()
        } catch {
            print(error)
        }
        tracker.start()
        resetTimer()
    }
    
    func resetTimer() {
        if timer != nil {
            timer?.invalidate()
            timer = nil
        }
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false)  { [weak self] timer in
            self?.delegate?.tunerUpdated(frequency: 0, note: Note.from(letter: .C, accidental: .natural, octave: 3), distance: 1000,
                                           amplitude: 0)
        }
    }
    
    func stop() {
        tracker.stop()
        engine.stop()
        if timer != nil {
            timer?.invalidate()
            timer = nil
        }
    }
    
    func update(_ pitch: AUValue, _ amp: AUValue) {
        // Reduces sensitivity to background noise to prevent random / fluctuating data.
        guard amp > 0.1 else {
            return
        }
        resetTimer()
        
        let frequency = Double(pitch)
        let amplitude = Double(amp)
        
        let note = Note.closestTo(frequency: frequency)
        let distance = frequency - note.frequency
        
        /* Call the delegate. */
        self.delegate?.tunerUpdated(frequency: frequency, note: note, distance: distance,
                                       amplitude: amplitude)
    }
}


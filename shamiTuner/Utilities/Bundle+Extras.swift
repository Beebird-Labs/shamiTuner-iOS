//
//  UIVIew+Extras.swift
//  ShamiTuner
//
//  Created by Chris Stoffel on 2/22/19.
//  Copyright © 2019 Chris Stoffel. All rights reserved.
//

import UIKit

extension Bundle {
    
    static func loadView<T>(fromNib name: String, withType type: T.Type) -> T {
        if let view = Bundle.main.loadNibNamed(name, owner: nil, options: nil)?.first as? T {
            return view
        }
        
        fatalError("Could not load view with type " + String(describing: type))
    }
}

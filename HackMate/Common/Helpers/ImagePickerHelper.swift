//
//  ImagePickerHelper.swift
//  HackMate
//
//  Created by Manik Lakhanpal on 18/11/25.
//

import UIKit
import PhotosUI

class ImagePickerHelper: NSObject {
    
    private weak var presentationController: UIViewController?
    private var completion: ((UIImage) -> Void)?
    
    init(presentationController: UIViewController) {
        self.presentationController = presentationController
        super.init()
    }
    
    func presentImagePicker(completion: @escaping (UIImage) -> Void) {
        self.completion = completion
        
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        presentationController?.present(picker, animated: true)
    }

    func presentCameraPicker(completion: @escaping (UIImage) -> Void) {
        self.completion = completion

        guard UIImagePickerController.isSourceTypeAvailable(.camera) else { return }

        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = self
        picker.allowsEditing = false
        presentationController?.present(picker, animated: true)
    }
    
    static func cropToCircle(image: UIImage) -> UIImage? {
        let imageSize = min(image.size.width, image.size.height)
        let imageRect = CGRect(x: (image.size.width - imageSize) / 2,
                              y: (image.size.height - imageSize) / 2,
                              width: imageSize,
                              height: imageSize)
        
        guard let cgImage = image.cgImage?.cropping(to: imageRect) else {
            return nil
        }
        
        let squareImage = UIImage(cgImage: cgImage, scale: image.scale, orientation: image.imageOrientation)
        
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: imageSize, height: imageSize))
        let circularImage = renderer.image { context in
            let rect = CGRect(x: 0, y: 0, width: imageSize, height: imageSize)
            
            context.cgContext.addEllipse(in: rect)
            context.cgContext.clip()
            
            squareImage.draw(in: rect)
        }
        
        return circularImage
    }
}

// MARK: - PHPickerViewControllerDelegate
extension ImagePickerHelper: PHPickerViewControllerDelegate {
    
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        
        guard let result = results.first else {
            return
        }
        
        result.itemProvider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
            if let image = object as? UIImage {
                DispatchQueue.main.async {
                    self?.completion?(image)
                }
            }
        }
    }
}

// MARK: - UIImagePickerControllerDelegate
extension ImagePickerHelper: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        picker.dismiss(animated: true)

        let image = (info[.editedImage] as? UIImage) ?? (info[.originalImage] as? UIImage)
        if let image {
            DispatchQueue.main.async { [weak self] in
                self?.completion?(image)
            }
        }
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}


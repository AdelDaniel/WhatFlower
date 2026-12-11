//
//  ViewController.swift
//  WhatFlower
//
//  Created by BSOE- Adel Nabil Bible Booster on 29/11/2026.
//

import UIKit
import CoreML
import Vision
import Alamofire
import SwiftyJSON
import SDWebImage

class ViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    
    @IBOutlet weak var FlowerDescriptionLabel: UILabel!
    @IBOutlet weak var imageView: UIImageView!
    private let picker = UIImagePickerController()
    private let wikipediaURl = "https://en.wikipedia.org/w/api.php"
    
    override func viewDidLoad() {
        super.viewDidLoad()
        picker.sourceType = .camera
        picker.allowsEditing = true
        picker.delegate = self
    }
    
    @IBAction func onCameraPressed(_ sender: UIBarButtonItem) {
        openCamera()
    }
    
    private func openCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.photoLibrary) else {
            print("Camera is not available")
            return
        }
        present(picker, animated: true)
    }
    
    
    
    // Called when the user takes a photo
    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        guard let image = info[.originalImage] as? UIImage else {
            picker.dismiss(animated: true)
            return
        }
        
        imageView.image = image
        picker.dismiss(animated: true)
        
        classifyImage(image)
    }
    
    // Called when the user cancels
    func imagePickerControllerDidCancel(
        _ picker: UIImagePickerController
    ) {
        picker.dismiss(animated: true)
    }
    
    private func classifyImage(_ image: UIImage) {
        if let ciImage = CIImage(image: image) {
            guard let model = try? VNCoreMLModel(for: FlowerShop().model) else {
                fatalError("Loading Core ML Model failed")
            }
            
            let request = VNCoreMLRequest(model: model) { (request, error) in
                guard let results = request.results as? [VNClassificationObservation], let firstResult = results.first else {
                    fatalError("Could Classify!")
                }
                
                print("Flower: \(firstResult.identifier)")
                print("Confidence: \(firstResult.confidence)")
                
                let flowerName = firstResult.identifier.capitalized
                self.navigationItem.title = flowerName
                self.requestInfo(flowerName)
            }
            
            do{
                let handler = VNImageRequestHandler(ciImage: ciImage)
                try handler.perform([request])
            }catch {
                print("Failed to perform classification.\(error.localizedDescription)")
                self.navigationController?.title = "Failed to perform classification.\(error.localizedDescription)"
            }
        }
    }
        
    
    
    
    private func requestInfo(_ flowerName: String) {
        let parameters : [String:String] = [
            "format" : "json",
            "action" : "query",
            "prop" : "extracts|pageimages",
            "exintro" : "",
            "explaintext" : "",
            "titles" : flowerName,
            "indexpageids": "",
            "redirects" : "1",
            "pithumbsize": "500"
        ]
        
        AF.request(wikipediaURl ,method: .get ,parameters:parameters).responseJSON { response in
            switch response.result {
            case .success(let value):
                print("JSON Data: \(value)")
                // Parse 'value' using SwiftyJSON or dictionary casting:
                // if let json = value as? [String: Any] { ... }
                
                let json = JSON(value)
                let query = json["query"];
                let pageId = query["pageids"][0].stringValue
                print("PageId \(pageId)")
                
                let page = json["query"]["pages"]["\(pageId)"]
                let description = page["extract"].stringValue
                let iamgeStringUrl = page["thumbnail"]["source"].stringValue
                let imageUrl = URL(string: iamgeStringUrl)
                print("extract: \(description)")
                
                self.FlowerDescriptionLabel.text = description
                self.imageView.sd_setImage(with: imageUrl)

            case .failure(let error):
                print("Error: \(error.localizedDescription)")
            }
            
        }
        
    }
}


/*
 This file builds the SwiftUI screen for image recognition using Core ML.
 It lets users choose an image, runs image classification, and then shows the top predicted labels with confidence scores.
 */


import SwiftUI
import PhotosUI
import UIKit
import ImageClassifierKit

@available(iOS 16.0, *)
struct ImageClassificationView: View {
    @StateObject private var viewModel = MediaAnalyzerViewModel()
    @State private var selectedImage: UIImage?
    @State private var showImagePicker = false
    @State private var photoPickerItem: PhotosPickerItem?
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 28) {
                    // MARK: - Image Selection Section
                    imageSection
                    
                    // MARK: - Predictions
                    if !viewModel.imagePredictions.isEmpty {
                        predictionsSection
                            .transition(.opacity.combined(with: .scale))
                    }
                    
                    // MARK: - Error Message
                    if let errorMessage = viewModel.errorMessage {
                        errorSection(errorMessage)
                    }
                    
                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
     
            }
            .scrollIndicators(.hidden)
            .background(
                LinearGradient(colors: [.white, .blue.opacity(0.04)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            )
            .navigationTitle("Image Classification")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        viewModel.resetImage()
                        selectedImage = nil
                    } label: {
                        Image(systemName: "arrow.clockwise.circle.fill")
                            .font(.title2)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.blue, .white)
                    }
                    .disabled(selectedImage == nil)
                }
            }
        }
        .onChange(of: photoPickerItem) { newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    selectedImage = image
                    viewModel.classifyImage(image, topK: 5)
                }
            }
        }
    }
    
    // MARK: - Image Section
    private var imageSection: some View {
        VStack(spacing: 18) {
            Group {
                if let image = selectedImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 260)
                        .clipShape(RoundedRectangle(cornerRadius: 18))
                        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 60))
                            .foregroundColor(.blue.opacity(0.6))
                        Text("Select an image to classify")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    .frame(height: 260)
                    .frame(maxWidth: .infinity)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 3)
                }
            }
            
            PhotosPicker(selection: $photoPickerItem, matching: .images) {
                Label("Select a Photo", systemImage: "photo.on.rectangle")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        LinearGradient(colors: [.blue, .blue.opacity(0.8)], startPoint: .leading, endPoint: .trailing)
                    )
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .shadow(color: .blue.opacity(0.25), radius: 6, x: 0, y: 2)
            }
            .buttonStyle(.plain)
            
            if viewModel.isBusy {
                ProgressView("Analyzing image...")
                    .progressViewStyle(CircularProgressViewStyle(tint: .blue))
                    .padding(.top, 8)
            }
        }
    }
    
    // MARK: - Predictions
    private var predictionsSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Predictions")
                .font(.title3)
                .bold()
            
            ForEach(viewModel.imagePredictions) { prediction in
                PredictionRow(prediction: prediction)
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 3)
    }
    
    // MARK: - Error Section
    private func errorSection(_ message: String) -> some View {
        HStack(alignment: .center, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.red)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.red)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Prediction Row
struct PredictionRow: View {
    let prediction: ImagePrediction
    
    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(prediction.label)
                    .font(.headline)
                
                ProgressView(value: prediction.confidence)
                    .tint(confidenceColor)
                    .scaleEffect(x: 1, y: 1.3, anchor: .center)
                    .animation(.easeInOut, value: prediction.confidence)
            }
            
            Spacer()
            
            Text(prediction.confidencePercent)
                .font(.headline)
                .foregroundColor(confidenceColor)
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.06), radius: 3, x: 0, y: 2)
    }
    
    private var confidenceColor: Color {
        switch prediction.confidence {
        case 0.7...1.0: return .green
        case 0.4..<0.7: return .orange
        default: return .red
        }
    }
}

#if DEBUG
struct ImageClassificationView_Previews: PreviewProvider {
    static var previews: some View {
        ImageClassificationView()
    }
}
#endif


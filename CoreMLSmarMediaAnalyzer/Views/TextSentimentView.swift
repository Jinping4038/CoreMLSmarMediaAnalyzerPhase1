
/*
 This file builds the SwiftUI interface for text sentiment analysis.
 It lets users type or choose example sentences, runs Core ML sentiment analysis asynchronously through the MediaAnalyzerViewModel, and displays the sentiment result with emoji, confidence, and color-coded feedback.
 */

import SwiftUI
import SentimentClassifierKit

struct TextSentimentView: View {
    @StateObject private var viewModel = MediaAnalyzerViewModel()
    @State private var inputText: String = ""
    @FocusState private var isTextFieldFocused: Bool
    
    private let sampleTexts = [
        "I absolutely love this app! It's amazing!",
        "This is terrible. Worst experience ever.",
        "It's okay, nothing special.",
        "The weather is not nice today.",
        "I'm so happy with the results!",
        "I love your style.",
        "Your face looks like a foot."
    ]
    
    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    gradient: Gradient(colors: [.blue.opacity(0.1), .white]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 24) {
                        inputSection
                        
                        if let sentiment = viewModel.sentiment {
                            sentimentResultSection(sentiment)
                                .transition(.scale)
                        }
                        
                        if let errorMessage = viewModel.errorMessage {
                            errorSection(errorMessage)
                        }
                        
                        sampleTextsSection
                    }
                    .padding()
                }
            }
            .navigationTitle("Sentiment Analysis")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        viewModel.resetSentiment()
                        inputText = ""
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(inputText.isEmpty && viewModel.sentiment == nil)
                }
            }
        }
    }
    
    // MARK: - Input Section
    
    private var inputSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Enter your text below 👇")
                .font(.headline)
                .foregroundColor(.primary)
            
            TextEditor(text: $inputText)
                .padding()
                .frame(minHeight: 130)
                .background(.ultraThinMaterial)
                .cornerRadius(16)
                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                .focused($isTextFieldFocused)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.blue.opacity(isTextFieldFocused ? 0.8 : 0.2), lineWidth: 2)
                )
            
            HStack {
                Text("\(inputText.count) characters")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                if !inputText.isEmpty {
                    Button("Clear") {
                        inputText = ""
                        viewModel.resetSentiment()
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                }
            }
            
            Button {
                isTextFieldFocused = false
                viewModel.analyzeText(inputText)
            } label: {
                HStack {
                    if viewModel.isBusy {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Image(systemName: "waveform.path.ecg")
                        Text("Analyze Sentiment")
                            .bold()
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(colors: [Color.blue, Color.purple], startPoint: .leading, endPoint: .trailing)
                )
                .foregroundColor(.white)
                .cornerRadius(14)
                .shadow(color: Color.blue.opacity(0.3), radius: 5, x: 0, y: 3)
            }
            .disabled(inputText.isEmpty || viewModel.isBusy)
        }
    }
    
    // MARK: - Result Section
    
    private func sentimentResultSection(_ sentiment: SentimentOutput) -> some View {
        VStack(spacing: 20) {
            Text(sentiment.emoji)
                .font(.system(size: 80))
                .shadow(radius: 2)
            
            Text(sentiment.label.capitalized)
                .font(.title)
                .bold()
                .foregroundColor(sentimentColor(for: sentiment.label))
            
            VStack(spacing: 8) {
                Text("Confidence: \(sentiment.confidencePercent)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                ProgressView(value: sentiment.confidence)
                    .tint(sentimentColor(for: sentiment.label))
            }
            
            if let score = sentiment.sentimentScore {
                VStack(spacing: 4) {
                    Text("Sentiment Score")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(String(format: "%.2f", score))
                        .font(.title3)
                        .bold()
                    Text("(-1 = negative, +1 = positive)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(sentimentColor(for: sentiment.label).opacity(0.1))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        .animation(.easeInOut, value: sentiment.label)
    }
    
    // MARK: - Sample Section
    
    private var sampleTextsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Try Sample Texts")
                .font(.headline)
                .padding(.horizontal, 4)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(sampleTexts, id: \.self) { text in
                    Button {
                        inputText = text
                        viewModel.analyzeText(text)
                    } label: {
                        Text(text)
                            .font(.subheadline)
                            .foregroundColor(.primary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                            .padding()
                            .frame(height: 90) // keeps all cards same height
                            .background(.ultraThinMaterial)
                            .cornerRadius(12)
                            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
                    }
                }
            }
        }
    }


    
    // MARK: - Error Section
    
    private func errorSection(_ message: String) -> some View {
        HStack(alignment: .top) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.red)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.red)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.red.opacity(0.1))
        .cornerRadius(10)
        .shadow(color: .red.opacity(0.2), radius: 2, x: 0, y: 1)
    }
    
    // MARK: - Helper
    
    private func sentimentColor(for label: String) -> Color {
        switch label.lowercased() {
        case "positive": return .green
        case "negative": return .red
        case "neutral": return .orange
        default: return .gray
        }
    }
}

// MARK: - Preview

#Preview {
    TextSentimentView()
}

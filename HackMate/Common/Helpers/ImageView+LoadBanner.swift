//
//  ImageView+LoadBanner.swift
//  HackMate
//
//  Loads images from Supabase (URL), local file path, or asset catalog.
//  Uses an in-memory NSCache so each URL is downloaded only once per session.
//  Shows shimmer while fetching; uses configurable placeholder on failure.
//

import UIKit
import ObjectiveC

// MARK: - Shared image cache
/// One shared cache for the whole app – keyed by URL string.
private let imageCache: NSCache<NSString, UIImage> = {
    let cache = NSCache<NSString, UIImage>()
    cache.countLimit = 150          // max images kept in memory
    cache.totalCostLimit = 60 * 1024 * 1024  // ~60 MB cap
    return cache
}()

// MARK: - Associated object keys
private var loadingImageURLKey: UInt8 = 0
private var shimmerLayerKey: UInt8 = 0

extension UIImageView {

    // MARK: - Private properties (per-instance via associated objects)

    private var loadingImageURL: String? {
        get { objc_getAssociatedObject(self, &loadingImageURLKey) as? String }
        set { objc_setAssociatedObject(self, &loadingImageURLKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    private var shimmerLayer: CAGradientLayer? {
        get { objc_getAssociatedObject(self, &shimmerLayerKey) as? CAGradientLayer }
        set { objc_setAssociatedObject(self, &shimmerLayerKey, newValue, .OBJC_ASSOCIATION_RETAIN_NONATOMIC) }
    }

    // MARK: - Public API

    /// Loads an image from a URL, local file path, or asset catalog.
    ///
    /// - Results are cached in memory so the image is served instantly on
    ///   subsequent calls (e.g. scrolling back into view or reopening a
    ///   detail screen).
    /// - A shimmer animation is shown while the download is in progress.
    /// - Stale requests are automatically cancelled when a cell is reused.
    /// - On failure or missing: shows the provided placeholder.
    /// - placeholderTintColor: when set, applied when showing placeholder (e.g. for SF Symbols).
    func loadImage(from urlOrPath: String?, placeholder: UIImage? = UIImage(named: "home"), placeholderTintColor: UIColor? = nil) {
        let fallback = placeholder ?? UIImage(named: "home")

        // Guard against nil / empty
        guard let path = urlOrPath, !path.isEmpty else {
            stopShimmer()
            loadingImageURL = nil
            image = fallback
            if let tint = placeholderTintColor { tintColor = tint }
            return
        }

        // ── Remote URL ────────────────────────────────────────────────────
        if path.hasPrefix("http"), let url = URL(string: path) {
            let cacheKey = path as NSString

            // 1. Cache hit → instant display, no shimmer needed
            if let cached = imageCache.object(forKey: cacheKey) {
                stopShimmer()
                loadingImageURL = nil
                image = cached
                tintColor = nil
                return
            }

            // 2. Cache miss → show shimmer + download
            loadingImageURL = path
            image = nil
            startShimmer()

            let request = URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 30)
            URLSession.shared.dataTask(with: request) { [weak self] data, _, _ in
                guard let self else { return }

                if let data, let img = UIImage(data: data) {
                    imageCache.setObject(img, forKey: cacheKey)
                    DispatchQueue.main.async {
                        guard self.loadingImageURL == path else { return }
                        self.stopShimmer()
                        self.loadingImageURL = nil
                        self.tintColor = nil
                        UIView.transition(with: self, duration: 0.2, options: .transitionCrossDissolve) {
                            self.image = img
                        }
                    }
                } else {
                    // Network failure
                    DispatchQueue.main.async {
                        guard self.loadingImageURL == path else { return }
                        self.stopShimmer()
                        self.loadingImageURL = nil
                        self.image = fallback
                        if let tint = placeholderTintColor { self.tintColor = tint }
                    }
                }
            }.resume()

            return
        }

        // ── Local file ────────────────────────────────────────────────────
        if FileManager.default.fileExists(atPath: path), let img = UIImage(contentsOfFile: path) {
            stopShimmer()
            loadingImageURL = nil
            image = img
            tintColor = nil
            return
        }

        // ── Asset catalog ─────────────────────────────────────────────────
        if let img = UIImage(named: path) {
            stopShimmer()
            loadingImageURL = nil
            image = img
            tintColor = nil
            return
        }

        // ── Fallback ──────────────────────────────────────────────────────
        stopShimmer()
        loadingImageURL = nil
        image = fallback
        if let tint = placeholderTintColor { tintColor = tint }
    }

    /// Loads a hackathon banner from a URL, local file path, or asset catalog.
    /// Delegates to loadImage with the default "home" placeholder.
    func loadHackathonBanner(from bannerImage: String?) {
        loadImage(from: bannerImage, placeholder: UIImage(named: "home"))
    }

    // MARK: - Cache utilities

    /// Pre-warms the cache for a URL so it is ready before the user scrolls to it.
    static func prefetchBanner(urlString: String) {
        guard
            urlString.hasPrefix("http"),
            let url = URL(string: urlString),
            imageCache.object(forKey: urlString as NSString) == nil
        else { return }

        URLSession.shared.dataTask(with: url) { data, _, _ in
            guard let data, let img = UIImage(data: data) else { return }
            imageCache.setObject(img, forKey: urlString as NSString)
        }.resume()
    }

    /// Removes a specific URL from the cache (e.g. after a banner is updated).
    static func evictBannerCache(for urlString: String) {
        imageCache.removeObject(forKey: urlString as NSString)
    }

    // MARK: - Shimmer helpers

    private func startShimmer() {
        // Remove any existing shimmer first
        stopShimmer()

        backgroundColor = UIColor(white: 0.18, alpha: 1.0)

        let gradient = CAGradientLayer()
        gradient.frame = bounds.isEmpty
            ? CGRect(x: 0, y: 0, width: 200, height: 200)  // fallback before layout
            : bounds
        gradient.startPoint = CGPoint(x: 0, y: 0.5)
        gradient.endPoint   = CGPoint(x: 1, y: 0.5)
        gradient.colors = [
            UIColor(white: 0.18, alpha: 1).cgColor,
            UIColor(white: 0.28, alpha: 1).cgColor,
            UIColor(white: 0.18, alpha: 1).cgColor
        ]
        gradient.locations = [0.0, 0.5, 1.0]
        layer.addSublayer(gradient)
        shimmerLayer = gradient

        let animation = CABasicAnimation(keyPath: "locations")
        animation.fromValue = [-1.0, -0.5, 0.0]
        animation.toValue   = [1.0,  1.5,  2.0]
        animation.duration  = 1.2
        animation.repeatCount = .infinity
        gradient.add(animation, forKey: "shimmer")
    }

    private func stopShimmer() {
        shimmerLayer?.removeFromSuperlayer()
        shimmerLayer = nil
        backgroundColor = .clear
    }
}

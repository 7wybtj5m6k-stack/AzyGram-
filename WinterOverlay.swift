import Foundation
import UIKit

private let items = [("snow", "Снег"), ("cats", "Бегающие коты"), ("garland", "Гирлянда"), ("sleepy", "Спящий кот"), ("paws", "Следы лапок")]

private func isOn(_ key: String) -> Bool {
    return UserDefaults.standard.object(forKey: "winter." + key) as? Bool ?? true
}

final class WinterOverlay: NSObject, UIGestureRecognizerDelegate {
    static let shared = WinterOverlay()
    private weak var window: UIWindow?
    private var overlay: UIView?

    func start(in window: UIWindow) {
        self.window = window
        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
        let menu = UILongPressGestureRecognizer(target: self, action: #selector(openMenu(_:)))
        menu.numberOfTouchesRequired = 2
        menu.minimumPressDuration = 0.8
        for recognizer in [tap, menu] as [UIGestureRecognizer] {
            recognizer.cancelsTouchesInView = false
            recognizer.delaysTouchesEnded = false
            recognizer.delegate = self
            window.addGestureRecognizer(recognizer)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { self.reload() }
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        return true
    }

    func reload() {
        guard let window = window else { return }
        overlay?.removeFromSuperview()
        let view = UIView(frame: window.bounds)
        view.isUserInteractionEnabled = false
        view.layer.zPosition = 1000
        window.addSubview(view)
        overlay = view

        let size = view.bounds.size
        let top = window.safeAreaInsets.top
        let bottom = size.height - window.safeAreaInsets.bottom - 62
        if isOn("snow") { addSnow(view) }
        if isOn("garland") { addGarland(view, y: top) }
        if isOn("cats") {
            addRunner(view, "🐈", y: top + 70, duration: 7, toRight: true)
            addRunner(view, "🐈‍⬛", y: size.height * 0.6, duration: 11, toRight: false)
        }
        if isOn("sleepy") {
            addLabel(view, "🐱", 30, CGPoint(x: size.width - 40, y: bottom))
            let zzz = addLabel(view, "💤", 16, CGPoint(x: size.width - 20, y: bottom - 16))
            animate(zzz.layer, "position.y", from: bottom - 12, to: bottom - 36, duration: 2)
            animate(zzz.layer, "opacity", from: 1, to: 0, duration: 2)
        }
    }

    @discardableResult
    private func addLabel(_ view: UIView, _ text: String, _ fontSize: CGFloat, _ center: CGPoint) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: fontSize)
        label.sizeToFit()
        label.center = center
        view.addSubview(label)
        return label
    }

    private func animate(_ layer: CALayer, _ key: String, from: CGFloat, to: CGFloat, duration: CFTimeInterval, reverses: Bool = false) {
        let animation = CABasicAnimation(keyPath: key)
        animation.fromValue = from
        animation.toValue = to
        animation.duration = duration
        animation.autoreverses = reverses
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        layer.add(animation, forKey: key)
    }

    private func addRunner(_ view: UIView, _ emoji: String, y: CGFloat, duration: CFTimeInterval, toRight: Bool) {
        let cat = addLabel(view, emoji, 34, CGPoint(x: -40, y: y))
        // Кот-эмодзи смотрит влево, поэтому при беге вправо отражаем его
        if toRight { cat.transform = CGAffineTransform(scaleX: -1, y: 1) }
        let right = view.bounds.width + 40
        animate(cat.layer, "position.x", from: toRight ? -40 : right, to: toRight ? right : -40, duration: duration)
        animate(cat.layer, "position.y", from: y, to: y - 7, duration: 0.18, reverses: true)
    }

    private func addSnow(_ view: UIView) {
        let flake = UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            UIColor(red: 0.8, green: 0.9, blue: 1.0, alpha: 1.0).setFill()
            context.cgContext.fillEllipse(in: CGRect(x: 0, y: 0, width: 8, height: 8))
        }
        let cell = CAEmitterCell()
        cell.contents = flake.cgImage
        cell.birthRate = 9
        cell.lifetime = 20
        cell.velocity = 55
        cell.velocityRange = 25
        cell.emissionLongitude = .pi
        cell.emissionRange = .pi / 8
        cell.scale = 0.6
        cell.scaleRange = 0.4
        cell.alphaRange = 0.4

        let emitter = CAEmitterLayer()
        emitter.emitterPosition = CGPoint(x: view.bounds.midX, y: -10)
        emitter.emitterSize = CGSize(width: view.bounds.width, height: 1)
        emitter.emitterShape = .line
        // Направление частиц у линии считается от её нормали
        cell.emissionLongitude = .pi
        emitter.emitterCells = [cell]
        view.layer.addSublayer(emitter)
    }

    private func addGarland(_ view: UIView, y: CGFloat) {
        let colors: [UIColor] = [.systemRed, .systemYellow, .systemGreen, .systemBlue]
        let step = view.bounds.width / 6
        let wire = UIBezierPath()
        wire.move(to: CGPoint(x: 0, y: y))
        for i in 0 ..< 6 {
            let x = CGFloat(i) * step
            wire.addQuadCurve(to: CGPoint(x: x + step, y: y), controlPoint: CGPoint(x: x + step / 2, y: y + 18))
            let bulb = CALayer()
            bulb.frame = CGRect(x: x + step / 2 - 4, y: y + 8, width: 8, height: 11)
            bulb.cornerRadius = 4
            bulb.backgroundColor = colors[i % colors.count].cgColor
            view.layer.addSublayer(bulb)
            animate(bulb, "opacity", from: 1, to: 0.25, duration: i % 2 == 0 ? 0.7 : 1.1, reverses: true)
        }
        let line = CAShapeLayer()
        line.path = wire.cgPath
        line.strokeColor = UIColor.systemGray.cgColor
        line.fillColor = nil
        line.lineWidth = 1
        view.layer.addSublayer(line)
    }

    @objc private func tapped(_ recognizer: UITapGestureRecognizer) {
        guard isOn("paws"), let view = overlay else { return }
        let paw = addLabel(view, "🐾", 26, recognizer.location(in: view))
        UIView.animate(withDuration: 0.9, animations: { paw.alpha = 0 }, completion: { _ in paw.removeFromSuperview() })
    }

    @objc private func openMenu(_ recognizer: UILongPressGestureRecognizer) {
        guard recognizer.state == .began, var top = window?.rootViewController else { return }
        while let next = top.presentedViewController { top = next }
        if top is UINavigationController { return }
        top.present(UINavigationController(rootViewController: WinterSettingsController()), animated: true)
    }
}

private final class WinterSettingsController: UITableViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Зима и коты"
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(close))
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return items.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.textLabel?.text = items[indexPath.row].1
        cell.selectionStyle = .none
        let toggle = UISwitch()
        toggle.isOn = isOn(items[indexPath.row].0)
        toggle.tag = indexPath.row
        toggle.addTarget(self, action: #selector(changed(_:)), for: .valueChanged)
        cell.accessoryView = toggle
        return cell
    }

    @objc private func changed(_ toggle: UISwitch) {
        UserDefaults.standard.set(toggle.isOn, forKey: "winter." + items[toggle.tag].0)
        WinterOverlay.shared.reload()
    }

    @objc private func close() {
        dismiss(animated: true)
    }
}

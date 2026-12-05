import SwiftUI

private let pickerCalendar = Calendar(identifier: .gregorian)

struct ReminderDatePicker: View {
    @Binding var selection: Date
    @State private var showing = false

    var body: some View {
        Button { showing.toggle() } label: {
            HStack(spacing: 10) {
                Image(systemName: "calendar").foregroundStyle(Color.indigo)
                Text(selection.formatted(.dateTime.locale(Locale(identifier: "zh_CN")).year().month().day()))
                Text(selection.formatted(.verbatim("\(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased)):\(minute: .twoDigits)", locale: Locale(identifier: "zh_CN"), timeZone: .current, calendar: pickerCalendar)))
                    .monospacedDigit().foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "chevron.down").font(.caption).foregroundStyle(.secondary)
            }
            .font(.system(size: 13)).padding(12)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.indigo.opacity(showing ? 0.65 : 0.2)))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("选择提醒日期和时间")
        .popover(isPresented: $showing, arrowEdge: .bottom) {
            DateTimePanel(initial: selection) { selection = $0; showing = false }
        }
    }
}

private struct DateTimePanel: View {
    @State private var draft: Date
    @State private var month: Date
    let confirm: (Date) -> Void

    init(initial: Date, confirm: @escaping (Date) -> Void) {
        _draft = State(initialValue: initial)
        _month = State(initialValue: pickerCalendar.dateInterval(of: .month, for: initial)?.start ?? initial)
        self.confirm = confirm
    }

    private var days: [Date?] {
        let offset = (pickerCalendar.component(.weekday, from: month) + 5) % 7
        let count = pickerCalendar.range(of: .day, in: .month, for: month)?.count ?? 0
        return (0..<42).map { index in
            guard (0..<count).contains(index - offset) else { return nil }
            return pickerCalendar.date(byAdding: .day, value: index - offset, to: month)
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 8) {
                    HStack {
                        nav(-1, icon: "chevron.left", label: "上个月")
                        Spacer()
                        Text(month.formatted(.dateTime.locale(Locale(identifier: "zh_CN")).year().month(.wide))).font(.subheadline.weight(.semibold))
                        Spacer()
                        nav(1, icon: "chevron.right", label: "下个月")
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 7), spacing: 3) {
                        ForEach(["一", "二", "三", "四", "五", "六", "日"], id: \.self) { day in
                            Text(day).font(.caption).foregroundStyle(.secondary).frame(height: 22)
                        }
                        ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                            if let day { dayButton(day) } else { Color.clear.frame(height: 28) }
                        }
                    }
                }.frame(width: 232)
                Divider()
                timeColumn("小时", values: 0..<24, component: .hour)
                timeColumn("分钟", values: 0..<60, component: .minute)
            }.frame(height: 250)
            Divider()
            HStack(spacing: 10) {
                Button("现在") { quickDate(Date()) }.help("保存后立即提醒")
                Button("15 分钟后") { quickDate(TodoStore.defaultDue()) }
                Spacer()
                Button("确定") { confirm(draft) }.buttonStyle(.borderedProminent).tint(.indigo)
            }
        }.padding(14)
    }

    private func nav(_ amount: Int, icon: String, label: String) -> some View {
        Button {
            if let next = pickerCalendar.date(byAdding: .month, value: amount, to: month) { month = next }
        } label: {
            Image(systemName: icon).font(.caption.weight(.semibold)).frame(width: 26, height: 26)
                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
        }.buttonStyle(.plain).accessibilityLabel(label)
    }

    private func dayButton(_ day: Date) -> some View {
        let chosen = pickerCalendar.isDate(day, inSameDayAs: draft)
        let today = pickerCalendar.isDateInToday(day)
        return Button {
            setTime(on: day, hour: pickerCalendar.component(.hour, from: draft), minute: pickerCalendar.component(.minute, from: draft))
        } label: {
            Text("\(pickerCalendar.component(.day, from: day))")
                .font(.system(size: 12, weight: chosen ? .semibold : .regular))
                .foregroundStyle(chosen ? Color.white : Color.primary)
                .frame(maxWidth: .infinity).frame(height: 28)
                .background(chosen ? Color.indigo : .clear, in: RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(today && !chosen ? Color.indigo.opacity(0.5) : .clear))
        }.buttonStyle(.plain)
        .accessibilityLabel(day.formatted(.dateTime.locale(Locale(identifier: "zh_CN")).year().month().day()))
    }

    private func timeColumn(_ label: String, values: Range<Int>, component: Calendar.Component) -> some View {
        let selected = pickerCalendar.component(component, from: draft)
        return VStack(spacing: 8) {
            Text(label).font(.caption.weight(.medium)).foregroundStyle(.secondary).frame(height: 26)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(values, id: \.self) { value in
                            Button {
                                setTime(on: draft,
                                    hour: component == .hour ? value : pickerCalendar.component(.hour, from: draft),
                                    minute: component == .minute ? value : pickerCalendar.component(.minute, from: draft))
                            } label: {
                                Text(String(format: "%02d", value)).monospacedDigit().font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(value == selected ? Color.indigo : Color.primary)
                                    .frame(maxWidth: .infinity).frame(height: 28)
                                    .background(value == selected ? Color.indigo.opacity(0.13) : .clear, in: RoundedRectangle(cornerRadius: 6))
                            }.buttonStyle(.plain).accessibilityLabel("\(value)\(label)").id(value)
                        }
                    }
                }
                .task(id: selected) { proxy.scrollTo(selected, anchor: .center) }
            }
        }.frame(width: 44)
    }

    private func setTime(on day: Date, hour: Int, minute: Int) {
        var components = pickerCalendar.dateComponents([.year, .month, .day], from: day)
        components.hour = hour
        components.minute = minute
        if let date = pickerCalendar.date(from: components) { draft = date }
    }

    private func quickDate(_ date: Date) {
        draft = date
        month = pickerCalendar.dateInterval(of: .month, for: date)?.start ?? date
    }
}

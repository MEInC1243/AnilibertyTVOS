//
//  ContentView.swift
//  AnilibriaTV
//
//  Created by  ME on 18.12.2026.
//  Copyright © 2026 Иван Морозов. All rights reserved.
//

import SwiftUI
import AVKit

struct ContentView: View {
    @StateObject private var model = TVHomeModel()
    @State private var selectedTab: TVTab = .home
    @State private var selectedShow: TVShow?
    @State private var favoriteFilter: TVFavoriteFilter = .byAddedDate
    @Namespace private var focusNamespace
    @FocusState private var focusedTab: TVTab?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.10, green: 0.07, blue: 0.18), .black],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 48) {
                    header

                    if let message = model.errorMessage,
                       model.schedule.isEmpty,
                       model.scheduleDays.isEmpty,
                       selectedTab == .home {
                        errorState(message)
                    } else {
                        switch selectedTab {
                        case .home:
                            homeContent
                        case .schedule:
                            scheduleContent
                        case .settings:
                            settingsContent
                        case .favorites:
                            favoritesContent
                        }
                    }
                }
                .padding(.horizontal, 92)
                .padding(.top, 56)
                .padding(.bottom, 72)
            }
        }
        .preferredColorScheme(.dark)
        .task {
            await model.load()
            await model.restoreSession()
        }
        .sheet(item: $selectedShow) { show in
            showDetails(show)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 30) {
            HStack(spacing: 14) {
                Image("icon_anilibria")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 52, height: 52)
                    .foregroundStyle(.pink)
                    .focusable(false)

                Text("ANILIBRIA")
                    .font(.system(size: 38, weight: .black, design: .rounded))
                    .tracking(2)
                    .focusable(false)
            }

            tabButton(.home)
            tabButton(.schedule)
            if model.accountName != nil {
                tabButton(.favorites)
            }
            tabButton(.settings)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @ViewBuilder
    private func tabButton(_ tab: TVTab) -> some View {
        let button = Button {
            selectedTab = tab
        } label: {
            Text(tab.title)
                .font(.system(size: 26, weight: selectedTab == tab ? .bold : .medium))
                .frame(width: 208, height: 78)
                .background(selectedTab == tab ? Color.white.opacity(0.16) : .clear, in: Capsule())
                .overlay {
                    if focusedTab == tab {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.white.opacity(0.10))
                            .frame(width: 176, height: 52)
                    }
                }
        }
        .buttonStyle(.plain)
        .focused($focusedTab, equals: tab)
        .prefersDefaultFocus(tab == selectedTab, in: focusNamespace)

        if #available(tvOS 17.0, *) {
            button.focusEffectDisabled()
        } else {
            button
        }
    }

    @ViewBuilder
    private var homeContent: some View {
        if model.isLoading && model.schedule.isEmpty {
            ProgressView("Загружаем главную…")
                .font(.system(size: 25))
                .frame(maxWidth: .infinity, minHeight: 370, alignment: .center)
        } else {
            VStack(alignment: .leading, spacing: 36) {
                if model.accountName != nil && !model.favoriteUpdates.isEmpty {
                    favoriteUpdatesRail
                }

                if !model.schedule.isEmpty {
                    showRail(title: "Сегодня в расписании", shows: model.schedule)
                } else {
                    Text("Сегодня в расписании ничего нет")
                        .font(.system(size: 25))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var favoriteUpdatesRail: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("Новое в избранном")
                .font(.system(size: 34, weight: .bold))

            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 28) {
                    ForEach(model.favoriteUpdates) { update in
                        let show = TVShow(
                            id: update.show.id,
                            releaseID: update.show.releaseID,
                            title: update.show.title,
                            subtitle: update.episode.title,
                            description: update.show.description,
                            imageURL: update.show.imageURL,
                            destination: update.show.destination,
                            year: update.show.year,
                            addedAt: update.show.addedAt,
                            isOngoing: update.show.isOngoing
                        )
                        Button {
                            selectedShow = show
                        } label: {
                            ShowCard(show: show)
                        }
                        .buttonStyle(.card)
                    }
                }
                .padding(.vertical, 22)
                .padding(.horizontal, 8)
            }
        }
    }

    private var scheduleContent: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Расписание на неделю")
                .font(.system(size: 38, weight: .bold))

            if model.scheduleDays.isEmpty {
                if model.isLoading {
                    ProgressView("Загружаем расписание…")
                        .font(.system(size: 24))
                } else {
                    Text("В расписании пока нет опубликованных эпизодов.")
                        .font(.system(size: 25))
                        .foregroundStyle(.secondary)
                }
            } else {
                ForEach(model.scheduleDays) { day in
                    showRail(title: day.title, shows: day.shows)
                }
            }
        }
    }

    private var settingsContent: some View {
        TVSettingsView(model: model)
    }

    private var favoritesContent: some View {
        VStack(alignment: .leading, spacing: 28) {
            HStack {
                Text("Избранные")
                    .font(.system(size: 38, weight: .bold))

                Spacer()

                Picker("Сортировка избранного", selection: $favoriteFilter) {
                    Text("По годам")
                        .font(.system(size: 16, weight: .medium))
                        .tag(TVFavoriteFilter.byYear)
                    Text("По дате добавления")
                        .font(.system(size: 16, weight: .medium))
                        .tag(TVFavoriteFilter.byAddedDate)
                }
                .pickerStyle(.segmented)
                .frame(width: 520)
                .onMoveCommand { direction in
                    if direction == .up {
                        focusedTab = .favorites
                    }
                }
            }

            if model.accountName == nil {
                Text("Войдите в аккаунт в настройках, чтобы загрузить избранное.")
                    .font(.system(size: 25))
                    .foregroundStyle(.secondary)
            } else if model.favorites.isEmpty {
                Text("В избранном пока нет тайтлов.")
                    .font(.system(size: 25))
                    .foregroundStyle(.secondary)
            } else if favoriteFilter == .byYear {
                favoritesByYear
            } else {
                favoritesTable
            }
        }
    }

    private var favoritesByYear: some View {
        let years = Dictionary(grouping: model.favorites) { $0.year }
            .sorted { left, right in
                (left.key ?? 0) > (right.key ?? 0)
            }
        return VStack(alignment: .leading, spacing: 24) {
            ForEach(years, id: \.key) { group in
                let title = group.key.map(String.init) ?? "Год не указан"
                showRail(title: title, shows: group.value)
            }
        }
    }

    private var favoritesTable: some View {
        let columns = Array(repeating: GridItem(.fixed(220), spacing: 28), count: 6)
        let shows = model.favorites.sorted {
            ($0.addedAt ?? .distantPast) > ($1.addedAt ?? .distantPast)
        }
        return LazyVGrid(columns: columns, alignment: .leading, spacing: 32) {
            ForEach(shows) { show in
                Button {
                    selectedShow = show
                } label: {
                    ShowCard(show: show)
                }
                .buttonStyle(.card)
            }
        }
        .padding(.vertical, 12)
    }

    private func showRail(title: String, shows: [TVShow]) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            Text(title)
                .font(.system(size: 34, weight: .bold))

            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 28) {
                    ForEach(shows) { show in
                        Button {
                            selectedShow = show
                        } label: {
                            ShowCard(show: show)
                        }
                        .buttonStyle(.card)
                    }
                }
                .padding(.vertical, 22)
                .padding(.horizontal, 8)
            }
        }
    }

    private func errorState(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 54, weight: .medium))
                .foregroundStyle(Color.pink)
            Text("Лента пока недоступна")
                .font(.system(size: 38, weight: .bold))
            Text(message)
                .font(.system(size: 25))
                .foregroundStyle(.secondary)
            Button("Попробовать снова") {
                Task { await model.load() }
            }
            .buttonStyle(.borderedProminent)
            .tint(.pink)
        }
        .frame(maxWidth: .infinity, minHeight: 460, alignment: .center)
    }

    private func showDetails(_ show: TVShow) -> some View {
        TVShowDetailsView(show: show, model: model)
    }
}

private struct TVShowDetailsView: View {
    let show: TVShow
    let model: TVHomeModel

    @State private var episodes: [TVEpisode] = []
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var selectedEpisode: TVEpisode?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                HStack(alignment: .top, spacing: 36) {
                    RemoteImage(url: show.imageURL)
                        .frame(width: 270, height: 405)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                    VStack(alignment: .leading, spacing: 18) {
                        Text(show.title)
                            .font(.system(size: 42, weight: .bold))
                        Text(show.subtitle)
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(Color.pink)
                        if !show.description.isEmpty {
                            Text(show.description)
                                .font(.system(size: 21))
                                .lineLimit(5)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 18) {
                    Text("Серии")
                        .font(.system(size: 34, weight: .bold))

                    if isLoading {
                        ProgressView("Загружаем серии…")
                            .font(.system(size: 23))
                    } else if show.releaseID == nil {
                        Text("Для этого материала список серий недоступен.")
                            .font(.system(size: 22))
                            .foregroundStyle(.secondary)
                    } else if let errorMessage {
                        Text(errorMessage)
                            .font(.system(size: 22))
                            .foregroundStyle(.secondary)
                    } else if episodes.isEmpty {
                        Text("Серии пока не опубликованы.")
                            .font(.system(size: 22))
                            .foregroundStyle(.secondary)
                    } else {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            ForEach(episodes) { episode in
                                let isWatched = model.isEpisodeWatched(show: show, episode: episode)
                                Button {
                                    selectedEpisode = episode
                                } label: {
                                    HStack {
                                        Label(episode.title, systemImage: "play.fill")
                                            .font(.system(size: 23, weight: .medium))
                                            .frame(maxWidth: .infinity, alignment: .leading)

                                        if isWatched {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 28, weight: .bold))
                                                .foregroundStyle(.green)
                                        } else if episode.videoURL == nil {
                                            Text("Видео недоступно")
                                                .font(.system(size: 17))
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    .padding(.horizontal, 22)
                                    .padding(.vertical, 16)
                                    .background(isWatched ? Color.white.opacity(0.15) : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                                }
                                .buttonStyle(.card)
                                .disabled(episode.videoURL == nil)
                            }
                        }
                    }
                }
            }
            .padding(64)
        }
        .background(Color(red: 0.10, green: 0.07, blue: 0.18))
        .fullScreenCover(item: $selectedEpisode) { episode in
            if let url = episode.videoURL {
                TVEpisodePlayerView(url: url, show: show, episode: episode, model: model)
            }
        }
        .task(id: show.id) {
            episodes = []
            errorMessage = nil
            isLoading = true
            guard show.releaseID != nil else {
                isLoading = false
                return
            }
            do {
                episodes = try await model.episodes(for: show)
            } catch {
                errorMessage = "Не удалось загрузить список серий. Попробуйте открыть тайтл позже."
            }
            isLoading = false
        }
    }
}

private struct TVSettingsView: View {
    @ObservedObject var model: TVHomeModel
    @State private var login = ""
    @State private var password = ""
    @State private var isEditingText = false
    @FocusState private var focusedField: TVAuthField?
    @Namespace private var authNamespace

    private enum TVAuthField: Hashable {
        case login, password, submit
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            Text("Настройки")
                .font(.system(size: 38, weight: .bold))

            if let accountName = model.accountName {
                VStack(alignment: .leading, spacing: 20) {
                    Label("Аккаунт: \(accountName)", systemImage: "person.crop.circle.fill")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(.green)

                    HStack(spacing: 24) {
                        Button {
                            Task { await model.refreshFavorites() }
                        } label: {
                            Label("Подгрузить избранное", systemImage: "arrow.clockwise")
                                .font(.system(size: 22, weight: .semibold))
                                .padding(.horizontal, 20)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.pink)

                        Button("Выйти из аккаунта") {
                            model.signOut()
                        }
                        .font(.system(size: 22, weight: .semibold))
                        .buttonStyle(.bordered)
                    }

                    if model.authError != nil {
                        Text(model.authError!)
                            .font(.system(size: 22))
                            .foregroundStyle(.red)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Авторизация в аккаунт")
                        .font(.system(size: 28, weight: .bold))

                    TextField("Логин или email", text: $login, onEditingChanged: { editing in
                        isEditingText = editing
                    })
                        .font(.system(size: 28))
                        .textContentType(.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .frame(width: 620)
                        .focused($focusedField, equals: .login)
                        .prefersDefaultFocus(model.accountName == nil, in: authNamespace)
                        .submitLabel(.next)
                        .onSubmit { isEditingText = false }

                    TextField("Пароль", text: $password, onEditingChanged: { editing in
                        isEditingText = editing
                    })
                        .font(.system(size: 28))
                        .textContentType(.password)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .frame(width: 620)
                        .focused($focusedField, equals: .password)
                        .submitLabel(.done)
                        .onSubmit {
                            isEditingText = false
                            if !login.isEmpty && !password.isEmpty {
                                Task { await model.signIn(login: login, password: password) }
                            }
                        }

                    if let error = model.authError {
                        Text(error)
                            .font(.system(size: 21))
                            .foregroundStyle(.red)
                    }

                    Button {
                        Task { await model.signIn(login: login, password: password) }
                    } label: {
                        if model.isAuthenticating {
                            ProgressView()
                        } else {
                            Text("Войти")
                        }
                    }
                    .font(.system(size: 22, weight: .bold))
                    .buttonStyle(.borderedProminent)
                    .tint(.pink)
                    .disabled(model.isAuthenticating)
                    .onMoveCommand { direction in
                        if !isEditingText && direction == .up { focusedField = .password }
                    }
                    .focused($focusedField, equals: .submit)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
        .focusSection()
        .onMoveCommand { _ in
            // Во время ввода текста пульт не должен менять фокус интерфейса.
        }
        .onAppear {
            if model.accountName == nil {
                DispatchQueue.main.async {
                    focusedField = .login
                }
            }
        }
    }
}

private enum TVFavoriteFilter: String, Hashable {
    case byYear
    case byAddedDate
}

private enum TVTab {
    case home
    case schedule
    case settings
    case favorites

    var title: String {
        switch self {
        case .home: "Главная"
        case .schedule: "Расписание"
        case .settings: "Настройки"
        case .favorites: "Избранное"
        }
    }
}

private struct FeaturedShowCard: View {
    let show: TVShow

    var body: some View {
        ZStack(alignment: .leading) {
            RemoteImage(url: show.imageURL)
                .overlay {
                    LinearGradient(
                        colors: [.black.opacity(0.85), .black.opacity(0.35), .clear],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                }

            VStack(alignment: .leading, spacing: 18) {
                Text("ВЫБОР ANILIBRIA")
                    .font(.system(size: 17, weight: .heavy))
                    .tracking(2)
                    .foregroundStyle(Color.pink)
                Text(show.title)
                    .font(.system(size: 42, weight: .bold))
                    .lineLimit(2)
                Text(show.subtitle)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))
                Label("Подробнее", systemImage: "play.fill")
                    .font(.system(size: 20, weight: .bold))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 13)
                    .background(Color.pink, in: Capsule())
            }
            .padding(44)
            .frame(maxWidth: 650, alignment: .leading)
        }
        .frame(height: 390)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

private struct ShowCard: View {
    let show: TVShow

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            RemoteImage(url: show.imageURL)
                .frame(width: 220, height: 330)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            Text(show.title)
                .font(.system(size: 21, weight: .bold))
                .lineLimit(2)
                .frame(width: 220, alignment: .leading)
            Text(show.subtitle)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(width: 220, alignment: .leading)
        }
        .padding(8)
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct TVEpisodePlayerView: View {
    let url: URL
    let show: TVShow
    let episode: TVEpisode
    let model: TVHomeModel

    @State private var player: AVPlayer?
    @State private var timeObserver: Any?

    var body: some View {
        Group {
            if let player {
                VideoPlayer(player: player)
                    .ignoresSafeArea()
                    .onAppear {
                        startPlayback()
                    }
                    .onDisappear {
                        saveCurrentTime()
                        player.pause()
                        if let timeObserver {
                            player.removeTimeObserver(timeObserver)
                        }
                    }
            } else {
                ProgressView("Подготовка видео…")
                    .task {
                        preparePlayer()
                    }
            }
        }
        .background(.black)
    }

    private func preparePlayer() {
        let newPlayer = AVPlayer(url: url)
        player = newPlayer
        let resumeTime = model.episodeResumeTime(show: show, episode: episode)
        if resumeTime > 5 {
            newPlayer.seek(to: CMTime(seconds: resumeTime, preferredTimescale: 600))
        }
        startObserving(player: newPlayer)
        newPlayer.play()
    }

    private func startPlayback() {
        guard let player else { return }
        if timeObserver == nil {
            startObserving(player: player)
        }
        player.play()
    }

    private func startObserving(player: AVPlayer) {
        let interval = CMTime(seconds: 1, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { time in
            let seconds = CMTimeGetSeconds(time)
            guard seconds.isFinite else { return }
            Task { @MainActor in
                model.saveEpisodeProgress(show: show, episode: episode, seconds: seconds)

                let duration = CMTimeGetSeconds(player.currentItem?.duration ?? .zero)
                if duration.isFinite && duration > 0 && seconds >= duration * 0.90 {
                    model.markEpisodeWatched(show: show, episode: episode)
                }
            }
        }
    }

    private func saveCurrentTime() {
        guard let player else { return }
        let seconds = CMTimeGetSeconds(player.currentTime())
        if seconds.isFinite && seconds > 0 {
            model.saveEpisodeProgress(show: show, episode: episode, seconds: seconds)
        }
    }
}

private struct RemoteImage: View {
    let url: URL?

    var body: some View {
        AsyncImage(url: url) { phase in
            if let image = phase.image {
                image
                    .resizable()
                    .scaledToFit()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [Color.purple.opacity(0.65), Color.pink.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image(systemName: "sparkles.tv")
                        .font(.system(size: 52, weight: .light))
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
    }
}

#Preview {
    ContentView()
}

import Foundation

struct NumaTurnResult {
    let valid: Bool
    let removed: Int
    let scoreGain: Int
    let deadlock: Bool
    let ended: Bool
}

actor NumaEngine {
    private(set) var state: NumaRoundState
    private let allowFa = true
    private let endlessRule: NumaEndlessRule?

    init(rows: Int = 8, cols: Int = 8, target: Int, moves: Int, endlessRule: NumaEndlessRule? = nil) {
        self.endlessRule = endlessRule
        let board = NumaBoard(rows: rows, cols: cols, grid: Array(repeating: Array(repeating: nil, count: cols), count: rows))
        self.state = NumaRoundState(board: board, score: 0, combo: 0, fever: 0, movesLeft: moves, bestChain: 0, target: target, deadlockCount: 0, finished: false, won: false)
        refillAll()
    }

    func snapshot() -> NumaRoundState { state }

    func apply(path: [Int]) -> NumaTurnResult {
        guard !state.finished else {
            return NumaTurnResult(valid: false, removed: 0, scoreGain: 0, deadlock: false, ended: true)
        }
        let coords = decode(path)
        guard isValidChain(coords) else {
            state.combo = 0
            return NumaTurnResult(valid: false, removed: 0, scoreGain: 0, deadlock: false, ended: false)
        }
        let removed = coords.count
        remove(coords)
        collapse()
        refillAll()
        state.movesLeft -= 1
        state.combo += 1
        state.bestChain = max(state.bestChain, removed)
        state.fever = min(100, state.fever + removed * 3)

        let feverMulti = state.fever >= 80 ? 2 : 1
        let comboMulti = max(1, state.combo)
        let scoreGain = removed * removed * 8 * comboMulti * feverMulti
        state.score += scoreGain

        let deadlock = !hasAnyValidChain()
        if deadlock { state.deadlockCount += 1 }

        if state.score >= state.target {
            state.finished = true
            state.won = true
        } else if state.movesLeft <= 0 {
            state.finished = true
            state.won = false
        }
        return NumaTurnResult(valid: true, removed: removed, scoreGain: scoreGain, deadlock: deadlock, ended: state.finished)
    }

    func reshuffle() {
        var bag: [NumaTile] = []
        for row in 0..<state.board.rows {
            for col in 0..<state.board.cols {
                if let t = state.board.grid[row][col] { bag.append(t) }
            }
        }
        bag.shuffle()
        var index = 0
        for row in 0..<state.board.rows {
            for col in 0..<state.board.cols {
                state.board.grid[row][col] = bag[index]
                index += 1
            }
        }
    }

    func hintPath(minLength: Int = 3) -> [Int] {
        if let path = hintFromRules(minLength: minLength) {
            return path
        }
        let rows = state.board.rows
        let cols = state.board.cols
        var best: [(Int, Int)] = []

        for row in 0..<rows {
            for col in 0..<cols {
                guard let tile = state.board.grid[row][col], !tile.isFa else { continue }
                var visited = Set<Int>()
                var path: [(Int, Int)] = []
                dfs(row: row, col: col, expected: tile.value, visited: &visited, path: &path, best: &best)
            }
        }

        if best.count < minLength { return [] }
        return best.map { $0.0 * cols + $0.1 }
    }

    private func refillAll() {
        for row in 0..<state.board.rows {
            for col in 0..<state.board.cols where state.board.grid[row][col] == nil {
                state.board.grid[row][col] = randomTile()
            }
        }
    }

    private func collapse() {
        let rows = state.board.rows
        let cols = state.board.cols
        for col in 0..<cols {
            var write = rows - 1
            for row in stride(from: rows - 1, through: 0, by: -1) {
                if let tile = state.board.grid[row][col] {
                    state.board.grid[write][col] = tile
                    if write != row { state.board.grid[row][col] = nil }
                    write -= 1
                }
            }
            while write >= 0 {
                state.board.grid[write][col] = nil
                write -= 1
            }
        }
    }

    private func remove(_ coords: [(Int, Int)]) {
        for (r, c) in coords { state.board.grid[r][c] = nil }
    }

    private func randomTile() -> NumaTile {
        if allowFa && Int.random(in: 0..<24) == 1 {
            return NumaTile(suit: .dots, value: 1, isFa: true)
        }
        return NumaTile(suit: NumaSuit.allCases.randomElement()!, value: Int.random(in: 1...9))
    }

    private func hasAnyValidChain() -> Bool {
        if endlessRule != nil {
            return hasAnyValidEndlessChainFast()
        }
        let rows = state.board.rows
        let cols = state.board.cols
        for row in 0..<rows {
            for col in 0..<cols {
                guard let curr = state.board.grid[row][col], !curr.isFa else { continue }
                let nextValue = curr.value + 1
                for (nr, nc) in neighbors(row: row, col: col, rows: rows, cols: cols) {
                    if let next = state.board.grid[nr][nc], !next.isFa, next.value == nextValue {
                        return true
                    }
                }
            }
        }
        return false
    }

    private func hasAnyValidEndlessChainFast() -> Bool {
        let total = state.board.rows * state.board.cols
        for a in 0..<total {
            let ar = a / state.board.cols
            let ac = a % state.board.cols
            guard state.board.grid[ar][ac] != nil else { continue }
            for (br, bc) in neighbors(row: ar, col: ac, rows: state.board.rows, cols: state.board.cols) {
                let b = br * state.board.cols + bc
                if b == a || state.board.grid[br][bc] == nil { continue }
                for (cr, cc) in neighbors(row: br, col: bc, rows: state.board.rows, cols: state.board.cols) {
                    let c = cr * state.board.cols + cc
                    if c == a || c == b || state.board.grid[cr][cc] == nil { continue }
                    let coords = [(ar, ac), (br, bc), (cr, cc)]
                    if let rule = endlessRule, isValidEndlessChain(coords, rule: rule) {
                        return true
                    }
                }
            }
        }
        return false
    }

    private func isValidChain(_ coords: [(Int, Int)]) -> Bool {
        if let rule = endlessRule {
            return isValidEndlessChain(coords, rule: rule)
        }
        guard coords.count >= 3 else { return false }
        var used = Set<Int>()
        var values: [Int] = []
        for (idx, item) in coords.enumerated() {
            let key = item.0 * 100 + item.1
            if used.contains(key) { return false }
            used.insert(key)
            guard let tile = state.board.grid[item.0][item.1], !tile.isFa else { return false }
            values.append(tile.value)
            if idx > 0 {
                let prev = coords[idx - 1]
                if abs(prev.0 - item.0) > 1 || abs(prev.1 - item.1) > 1 { return false }
            }
        }
        for i in 1..<values.count where values[i] != values[i - 1] + 1 { return false }
        return true
    }

    private func isValidEndlessChain(_ coords: [(Int, Int)], rule: NumaEndlessRule) -> Bool {
        guard coords.count >= 3 else { return false }
        var used = Set<Int>()
        var tiles: [NumaTile] = []
        for (idx, item) in coords.enumerated() {
            let key = item.0 * state.board.cols + item.1
            if used.contains(key) { return false }
            used.insert(key)
            guard let tile = state.board.grid[item.0][item.1] else { return false }
            tiles.append(tile)
            if idx > 0 {
                let prev = coords[idx - 1]
                if abs(prev.0 - item.0) > 1 || abs(prev.1 - item.1) > 1 { return false }
            }
        }

        switch rule {
        case .tripletOnly:
            return isTripletLike(tiles, allowFa: false)
        case .sameSuitSeqOrTriplet:
            return isTripletLike(tiles, allowFa: false) || isSameSuitSequenceLike(tiles, allowFa: false)
        case .wildFaSeqOrTriplet:
            return isTripletLike(tiles, allowFa: true) || isSameSuitSequenceLike(tiles, allowFa: true)
        }
    }

    private func isTripletLike(_ tiles: [NumaTile], allowFa: Bool) -> Bool {
        let nonFa = tiles.filter { !$0.isFa }
        if nonFa.isEmpty { return allowFa }
        let first = nonFa[0]
        for tile in nonFa {
            if tile.value != first.value || tile.suit != first.suit { return false }
        }
        return allowFa || nonFa.count == tiles.count
    }

    private func isSameSuitSequenceLike(_ tiles: [NumaTile], allowFa: Bool) -> Bool {
        let nonFa = tiles.filter { !$0.isFa }
        if nonFa.isEmpty { return allowFa }
        let suit = nonFa[0].suit
        if nonFa.contains(where: { $0.suit != suit }) { return false }

        var values = nonFa.map { $0.value }
        values.sort()
        var need = 0
        for i in 1..<values.count {
            let diff = values[i] - values[i - 1]
            if diff == 0 { return false }
            if diff > 1 { need += diff - 1 }
        }
        let wild = tiles.count - nonFa.count
        if !allowFa && wild > 0 { return false }
        return need <= wild
    }

    private func hintFromRules(minLength: Int) -> [Int]? {
        guard let rule = endlessRule else { return nil }
        let rows = state.board.rows
        let cols = state.board.cols
        var best: [Int] = []

        for start in 0..<(rows * cols) {
            let sr = start / cols
            let sc = start % cols
            guard state.board.grid[sr][sc] != nil else { continue }
            var visited = Set<Int>()
            var path: [Int] = []
            dfsRulePath(current: start, visited: &visited, path: &path, best: &best, rule: rule, minLength: minLength, maxDepth: 6)
        }
        return best.count >= minLength ? best : []
    }

    private func dfsRulePath(current: Int, visited: inout Set<Int>, path: inout [Int], best: inout [Int], rule: NumaEndlessRule, minLength: Int, maxDepth: Int) {
        if visited.contains(current) { return }
        visited.insert(current)
        path.append(current)

        let coords = path.map { ($0 / state.board.cols, $0 % state.board.cols) }
        if isValidEndlessChain(coords, rule: rule), path.count >= minLength, path.count > best.count {
            best = path
        }

        if path.count < maxDepth {
            let r = current / state.board.cols
            let c = current % state.board.cols
            for (nr, nc) in neighbors(row: r, col: c, rows: state.board.rows, cols: state.board.cols) {
                let next = nr * state.board.cols + nc
                if !visited.contains(next), state.board.grid[nr][nc] != nil {
                    dfsRulePath(current: next, visited: &visited, path: &path, best: &best, rule: rule, minLength: minLength, maxDepth: maxDepth)
                }
            }
        }

        _ = path.popLast()
        visited.remove(current)
    }

    private func decode(_ path: [Int]) -> [(Int, Int)] {
        path.map { ($0 / state.board.cols, $0 % state.board.cols) }
    }

    private func neighbors(row: Int, col: Int, rows: Int, cols: Int) -> [(Int, Int)] {
        var result: [(Int, Int)] = []
        for dr in -1...1 {
            for dc in -1...1 {
                if dr == 0 && dc == 0 { continue }
                let nr = row + dr
                let nc = col + dc
                if nr >= 0 && nr < rows && nc >= 0 && nc < cols { result.append((nr, nc)) }
            }
        }
        return result
    }

    private func dfs(row: Int, col: Int, expected: Int, visited: inout Set<Int>, path: inout [(Int, Int)], best: inout [(Int, Int)]) {
        guard let tile = state.board.grid[row][col], !tile.isFa, tile.value == expected else { return }
        let key = row * 100 + col
        if visited.contains(key) { return }

        visited.insert(key)
        path.append((row, col))
        if path.count > best.count { best = path }

        let next = expected + 1
        if next <= 9 {
            for (nr, nc) in neighbors(row: row, col: col, rows: state.board.rows, cols: state.board.cols) {
                dfs(row: nr, col: nc, expected: next, visited: &visited, path: &path, best: &best)
            }
        }

        _ = path.popLast()
        visited.remove(key)
    }
}

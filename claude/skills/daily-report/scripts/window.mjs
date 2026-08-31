#!/usr/bin/env node
import { strict as assert } from 'node:assert'

const USAGE = `window.mjs [--now ISO] [--date YYYY-MM-DD] [--start H] [--end H] [--contains ISO] [--self-test]

Prints the report window as two ISO timestamps with the machine's local offset,
ready to paste into a gh search qualifier. Defaults to 8 to 2.`

function offset(date) {
  const total = -date.getTimezoneOffset()
  const sign = total < 0 ? '-' : '+'
  const abs = Math.abs(total)
  return `${sign}${String(Math.floor(abs / 60)).padStart(2, '0')}:${String(abs % 60).padStart(2, '0')}`
}

function iso(date) {
  const p = (n, w = 2) => String(n).padStart(w, '0')
  return `${p(date.getFullYear(), 4)}-${p(date.getMonth() + 1)}-${p(date.getDate())}` +
    `T${p(date.getHours())}:${p(date.getMinutes())}:${p(date.getSeconds())}${offset(date)}`
}

export function windowFor({ now = new Date(), date = null, startHour = 8, endHour = 2 } = {}) {
  const crosses = endHour <= startHour
  const anchor = date
    ? new Date(`${date}T00:00:00`)
    : new Date(now.getFullYear(), now.getMonth(), now.getDate())

  if (!date && crosses && now.getHours() < startHour) anchor.setDate(anchor.getDate() - 1)

  const start = new Date(anchor.getFullYear(), anchor.getMonth(), anchor.getDate(), startHour)
  const end = new Date(anchor.getFullYear(), anchor.getMonth(), anchor.getDate() + (crosses ? 1 : 0), endHour)
  return { start, end }
}

export function contains(win, instant) {
  return instant >= win.start && instant < win.end
}

function selfTest() {
  const at = (s) => new Date(s)
  const w = (opts) => {
    const { start, end } = windowFor(opts)
    return [iso(start), iso(end)]
  }
  const day = (s) => iso(new Date(s)).slice(0, 10)

  assert.equal(day(w({ now: at('2026-08-31T09:00:00') })[0]), '2026-08-31', 'after start, D is today')
  assert.equal(day(w({ now: at('2026-08-31T08:00:00') })[0]), '2026-08-31', 'start hour is inclusive')
  assert.equal(day(w({ now: at('2026-08-31T07:59:00') })[0]), '2026-08-30', 'before start, D is yesterday')
  assert.equal(day(w({ now: at('2026-09-01T00:30:00') })[0]), '2026-08-31', 'past midnight stays in the open window')
  assert.equal(day(w({ now: at('2026-09-01T05:00:00') })[0]), '2026-08-31', 'the 2-to-8 gap reports the window that just closed')
  assert.equal(day(w({ now: at('2026-01-01T00:30:00') })[0]), '2025-12-31', 'the window crosses a year boundary')
  assert.equal(day(w({ now: at('2026-03-01T00:30:00') })[0]), '2026-02-28', 'the window crosses a month boundary')

  const crossing = w({ now: at('2026-08-31T09:00:00') })
  assert.equal(day(crossing[1]), '2026-09-01', 'a crossing window ends the next day')

  const office = w({ now: at('2026-08-31T07:00:00'), startHour: 9, endHour: 18 })
  assert.equal(day(office[0]), '2026-08-31', 'a same-day window never rolls back')
  assert.equal(day(office[1]), '2026-08-31', 'a same-day window ends the same day')

  assert.equal(day(w({ now: at('2026-09-05T03:00:00'), date: '2026-08-31' })[0]), '2026-08-31', 'an explicit date wins over the clock')

  const win = windowFor({ now: at('2026-08-31T09:00:00') })
  assert.equal(contains(win, at('2026-08-31T23:59:00')), true, 'late evening is inside')
  assert.equal(contains(win, at('2026-09-01T01:59:00')), true, 'past midnight is inside')
  assert.equal(contains(win, at('2026-09-01T02:00:00')), false, 'the end hour is exclusive')
  assert.equal(contains(win, at('2026-08-31T07:59:00')), false, 'before the start hour is outside')

  const prev = windowFor({ now: at('2026-09-01T00:30:00') })
  assert.equal(contains(prev, at('2026-09-01T01:00:00')), true, 'one instant lands in exactly one window')
  assert.equal(contains(windowFor({ now: at('2026-09-01T09:00:00') }), at('2026-09-01T01:00:00')), false)

  console.log('window.mjs: 17 assertions passed')
}

const args = process.argv.slice(2)
const flag = (name) => {
  const i = args.indexOf(`--${name}`)
  return i === -1 ? null : args[i + 1]
}

if (args.includes('--help')) {
  console.log(USAGE)
} else if (args.includes('--self-test')) {
  selfTest()
} else {
  const win = windowFor({
    now: flag('now') ? new Date(flag('now')) : new Date(),
    date: flag('date'),
    startHour: flag('start') ? Number(flag('start')) : 8,
    endHour: flag('end') ? Number(flag('end')) : 2,
  })
  const probe = flag('contains')
  if (probe) {
    console.log(contains(win, new Date(probe)) ? 'in' : 'out')
  } else {
    console.log(`${iso(win.start)}..${iso(win.end)}`)
    console.log(`gh search prs --author=@me --updated='>=${iso(win.start)}' --limit 100 --json number,title,url,repository,state,updatedAt`)
  }
}

import { useEffect, useRef, useState, type ReactNode } from "react"
import { X } from "lucide-react"
import { Button } from "@/components/ui/button"
import { Input } from "@/components/ui/input"

type Catalog = "airports" | "airlines"
type Reference = { id: string }
type Result<T> = { url: string; items: T[] | null }

function useResults<T>(url: string, catalog: Catalog) {
  const [result, setResult] = useState<Result<T>>()
  useEffect(() => {
    if (!url) return
    const controller = new AbortController()
    const { signal } = controller
    const timer = window.setTimeout(() => {
      void fetch(url, { signal, headers: { Accept: "application/json" } })
        .then(async (response) => {
          if (!response.ok) throw new Error("search")
          const body = (await response.json()) as Record<Catalog, T[]>
          if (!signal.aborted) setResult({ url, items: body[catalog] ?? null })
        })
        .catch(() => {
          if (!signal.aborted) setResult({ url, items: null })
        })
    }, 220)
    return () => {
      window.clearTimeout(timer)
      controller.abort()
    }
  }, [url, catalog])
  return url === result?.url ? result.items : undefined
}

type Props<T> = {
  id: string
  catalog: Catalog
  searchUrl: string
  date?: string
  invalid?: boolean
  value: T | null
  onChange: (value: T | null) => void
  label: (value: T) => string
  option: (value: T) => ReactNode
  copy: {
    select: string
    placeholder: string
    clear: string
    loading: string
    error: string
    empty: string
  }
  missing?: (query: string) => ReactNode
}

export function ReferenceInput<T extends Reference>({
  id,
  catalog,
  searchUrl,
  date,
  invalid,
  value,
  onChange,
  label,
  option,
  copy,
  missing,
}: Props<T>) {
  const input = useRef<HTMLInputElement>(null)
  const [text, setText] = useState("")
  const [open, setOpen] = useState(false)
  const [active, setActive] = useState(-1)
  const query = text.trim()
  const expanded = open && !value && query.length >= 2
  const params = new URLSearchParams({ query })
  if (date) params.set("flight_date", date)
  const items = useResults<T>(
    expanded ? searchUrl + "?" + params.toString() : "",
    catalog,
  )
  const listId = id + "-results"
  const selected = items?.[active]
  function close() {
    setOpen(false)
    setActive(-1)
  }
  function choose(item: T) {
    input.current?.setCustomValidity("")
    onChange(item)
    setText("")
    close()
  }
  function type(next: string) {
    input.current?.setCustomValidity(next.trim() ? copy.select : "")
    if (value) onChange(null)
    setText(next)
    setOpen(true)
    setActive(-1)
  }
  return (
    <div
      className="min-w-0"
      onBlur={(event) => {
        if (!event.currentTarget.contains(event.relatedTarget)) close()
      }}
    >
      <div className="relative">
        <Input
          ref={input}
          id={id}
          role="combobox"
          autoComplete="off"
          maxLength={100}
          className={
            "h-10 truncate bg-background md:h-9 " +
            (value || text ? "pr-9" : "")
          }
          aria-autocomplete="list"
          aria-expanded={expanded}
          aria-controls={expanded ? listId : undefined}
          aria-activedescendant={
            selected ? listId + "-" + selected.id : undefined
          }
          aria-invalid={invalid || undefined}
          aria-describedby={invalid ? id + "-error" : undefined}
          placeholder={copy.placeholder}
          value={value ? label(value) : text}
          onFocus={(e) => {
            if (value) e.target.select()
            setOpen(true)
          }}
          onClick={() => setOpen(true)}
          onChange={(e) => type(e.target.value)}
          onKeyDown={(event) => {
            if (event.nativeEvent.isComposing) return
            if (event.key === "Escape" && expanded) {
              event.preventDefault()
              close()
            }
            if (event.key === "Enter" && !value) {
              event.preventDefault()
              const item = selected ?? items?.[0]
              if (item) choose(item)
            }
            if (event.key !== "ArrowDown" && event.key !== "ArrowUp") return
            event.preventDefault()
            setOpen(true)
            if (!items?.length) return
            const index =
              event.key === "ArrowDown"
                ? (active + 1) % items.length
                : active <= 0
                  ? items.length - 1
                  : active - 1
            setActive(index)
            document
              .getElementById(listId)
              ?.children[index]?.scrollIntoView({ block: "nearest" })
          }}
        />
        {(value || text) && (
          <Button
            type="button"
            variant="ghost"
            size="icon"
            aria-label={copy.clear}
            className="absolute right-1 top-1/2 -translate-y-1/2"
            onClick={() => {
              type("")
              input.current?.focus()
            }}
          >
            <X />
          </Button>
        )}
      </div>
      {expanded && (
        <div className="mt-1 rounded-lg border bg-background text-sm text-foreground shadow-sm">
          <div
            id={listId}
            role="listbox"
            aria-label={copy.placeholder}
            className="max-h-44 overflow-y-auto overscroll-contain"
          >
            {items?.map((item, i) => (
              <div
                key={item.id}
                id={listId + "-" + item.id}
                role="option"
                aria-selected={i === active}
                tabIndex={-1}
                className="flex cursor-pointer items-center gap-2 rounded-md p-2 hover:bg-muted aria-selected:bg-muted aria-selected:ring-1 aria-selected:ring-inset aria-selected:ring-primary"
                onMouseDown={(event) => event.preventDefault()}
                onClick={() => choose(item)}
                onKeyDown={(e) => {
                  if (e.key === "Enter") choose(item)
                }}
              >
                {option(item)}
              </div>
            ))}
          </div>
          {!items?.length && (
            <div className="p-2">
              <p role="status">
                {items === undefined
                  ? copy.loading
                  : items === null
                    ? copy.error
                    : copy.empty}
              </p>
              {items && missing?.(query)}
            </div>
          )}
        </div>
      )}
    </div>
  )
}

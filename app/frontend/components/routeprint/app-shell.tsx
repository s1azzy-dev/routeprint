import { usePage } from "@inertiajs/react"
import { Alert } from "@/components/ui/alert"
import { FormError } from "./form-feedback"
import type { ReactNode } from "react"

import SiteHeader from "./site-header"

export type ShellProps = {
  authenticated: boolean
  labels: {
    admin: string
    accountMenu: string
    brandName: string
    mainPage: string
    flights?: string
    signIn: string
    signOut: string
  }
  urls: {
    admin?: string
    home: string
    flights?: string | null
    signIn: string
    signOut: string
  }
}

type AppShellProps = {
  children: ReactNode
  shell: ShellProps
}

export default function AppShell({ children, shell }: AppShellProps) {
  const { flash } = usePage()
  return (
    <div className="flex min-h-dvh flex-col bg-background text-foreground">
      <SiteHeader {...shell} />
      {typeof flash?.notice === "string" && (
        <Alert
          role="status"
          className="rounded-none border-x-0 border-t-0 px-4"
        >
          {flash.notice}
        </Alert>
      )}
      {typeof flash?.alert === "string" && <FormError message={flash.alert} />}
      {children}
    </div>
  )
}

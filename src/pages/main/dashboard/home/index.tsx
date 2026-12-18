
import { PageMeta } from "@/components/shared/page-meta";
import {
  Card,
  CardContent,
  CardDescription,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import { useTranslations } from "@/i18n";
import {
  CalendarIcon,
  PageIcon,
  PieChartIcon,
  UserCircleIcon,
} from "@/icons";
import { Link } from "react-router";

const metrics = [
  {
    key: "students",
    label: "students",
    icon: UserCircleIcon,
    color: "bg-blue-50 text-blue-700 dark:bg-blue-500/10 dark:text-blue-300",
  },
  {
    key: "plans",
    label: "plans",
    icon: PageIcon,
    color: "bg-amber-50 text-amber-700 dark:bg-amber-500/10 dark:text-amber-300",
  },
  {
    key: "sessions",
    label: "sessions",
    icon: CalendarIcon,
    color: "bg-teal-50 text-teal-700 dark:bg-teal-500/10 dark:text-teal-300",
  },
  {
    key: "reports",
    label: "reports",
    icon: PieChartIcon,
    color: "bg-purple-50 text-purple-700 dark:bg-purple-500/10 dark:text-purple-300",
  },
];

export default function DashboardHome() {
  const t = useTranslations("dashboard");

  return (
    <>
      <PageMeta
        title="خطوة | لوحة التحكم"
        description="لوحة إدارة الخطط التربوية ومتابعة تقدم الطلبة"
      />

      <div className="space-y-6" dir="auto">
        {/* Welcome */}
        <section className="rounded-2xl bg-[#17375E] p-6 text-white md:p-8">
          <div className="max-w-2xl space-y-3">
            <p className="text-sm text-white/70">{t("welcomeLabel")}</p>
            <h1 className="text-2xl font-bold md:text-3xl">
              {t("welcomeTitle")}
            </h1>
            <p className="text-sm leading-7 text-white/80 md:text-base">
              {t("welcomeDescription")}
            </p>
          </div>
        </section>

        {/* Metrics */}
        <section>
          <div className="mb-4">
            <h2 className="text-lg font-semibold text-gray-800 dark:text-white">
              {t("overview")}
            </h2>
            <p className="mt-1 text-sm text-gray-500 dark:text-gray-400">
              {t("overviewDescription")}
            </p>
          </div>

          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
            {metrics.map((metric) => {
              const Icon = metric.icon;

              return (
                <Card key={metric.key} className="gap-4">
                  <CardContent className="flex items-center gap-4">
                    <div className={`rounded-xl p-3 ${metric.color}`}>
                      <Icon className="size-6" />
                    </div>

                    <div>
                      <p className="text-sm text-gray-500 dark:text-gray-400">
                        {t(`metrics.${metric.label}`)}
                      </p>
                      <p className="mt-1 text-2xl font-bold text-gray-800 dark:text-white">
                        —
                      </p>
                    </div>
                  </CardContent>
                </Card>
              );
            })}
          </div>
        </section>

        {/* Main content */}
        <div className="grid grid-cols-1 gap-6 xl:grid-cols-3">
          <Card className="xl:col-span-2">
            <CardHeader>
              <CardTitle>{t("recentActivity.title")}</CardTitle>
              <CardDescription>
                {t("recentActivity.description")}
              </CardDescription>
            </CardHeader>

            <CardContent>
              <div className="flex min-h-48 flex-col items-center justify-center rounded-xl border border-dashed border-gray-200 px-4 text-center dark:border-gray-700">
                <CalendarIcon className="mb-3 size-9 text-gray-400" />
                <p className="font-medium text-gray-700 dark:text-gray-200">
                  {t("recentActivity.emptyTitle")}
                </p>
                <p className="mt-1 text-sm text-gray-500 dark:text-gray-400">
                  {t("recentActivity.emptyDescription")}
                </p>
              </div>
            </CardContent>
          </Card>

          <Card>
            <CardHeader>
              <CardTitle>{t("quickLinks.title")}</CardTitle>
              <CardDescription>
                {t("quickLinks.description")}
              </CardDescription>
            </CardHeader>

            <CardContent className="space-y-3">
              <Link
                to="/students"
                className="flex items-center justify-between rounded-xl border border-gray-200 p-4 transition hover:border-[#17375E] dark:border-gray-700"
              >
                <span className="text-sm font-medium text-gray-700 dark:text-gray-200">
                  {t("quickLinks.students")}
                </span>
                <UserCircleIcon className="size-5 text-gray-500" />
              </Link>

              <Link
                to="/plans"
                className="flex items-center justify-between rounded-xl border border-gray-200 p-4 transition hover:border-[#17375E] dark:border-gray-700"
              >
                <span className="text-sm font-medium text-gray-700 dark:text-gray-200">
                  {t("quickLinks.plans")}
                </span>
                <PageIcon className="size-5 text-gray-500" />
              </Link>

              <Link
                to="/sessions"
                className="flex items-center justify-between rounded-xl border border-gray-200 p-4 transition hover:border-[#17375E] dark:border-gray-700"
              >
                <span className="text-sm font-medium text-gray-700 dark:text-gray-200">
                  {t("quickLinks.sessions")}
                </span>
                <CalendarIcon className="size-5 text-gray-500" />
              </Link>
            </CardContent>
          </Card>
        </div>

        <p className="text-center text-xs text-gray-400">
          {t("dataNotice")}
        </p>
      </div>
    </>
  );
}

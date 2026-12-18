
import {
  LayoutGridIcon,
  UserCircleIcon,
  CalendarIcon,
  ListIcon,
  TableIcon,
  PieChartIcon,
  PageIcon,
} from "@/icons";

import type { NavItem } from "./types";

export const navItems: NavItem[] = [
  // الرئيسية
  {
    icon: <LayoutGridIcon className="size-6" />,
    key: "dashboard",
    subItems: [{ key: "ecommerceHome", path: "/" }],
  },

  // إدارة الطلبة
  {
    icon: <UserCircleIcon className="size-6" />,
    key: "students",
    path: "/students",
  },

  // التقييمات
  {
    icon: <ListIcon className="size-6" />,
    key: "assessments",
    subItems: [
      { key: "initialAssessment", path: "/assessments/initial" },
      { key: "academicAssessment", path: "/assessments/academic" },
    ],
  },

  // الخطط التربوية
  {
    icon: <PageIcon className="size-6" />,
    key: "educationalPlans",
    path: "/plans",
  },

  // الأنشطة والجلسات
  {
    icon: <CalendarIcon className="size-6" />,
    key: "activitiesSessions",
    subItems: [
      { key: "activities", path: "/activities" },
      { key: "sessions", path: "/sessions" },
    ],
  },

  // متابعة التقدم
  {
    icon: <PieChartIcon className="size-6" />,
    key: "progressTracking",
    path: "/progress",
  },

  // التقارير
  {
    icon: <TableIcon className="size-6" />,
    key: "reports",
    path: "/reports",
  },
];

export const othersItems: NavItem[] = [
  // الملف الشخصي
  {
    icon: <UserCircleIcon className="size-6" />,
    key: "userProfile",
    path: "/profile",
  },
];

export const supportItems: NavItem[] = [];

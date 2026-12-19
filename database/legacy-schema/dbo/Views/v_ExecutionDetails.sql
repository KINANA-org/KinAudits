
CREATE VIEW [dbo].[v_ExecutionDetails]
AS
SELECT        E.executionId, E.executionName, E.executionNameEN, E.campaignId, E.fromPeriodId, E.toPeriodId, E.fromScheduleId, E.toScheduleId, E.fromDate, E.toDate, E.executionStartTime, E.executionEndTime, 
                         E.statusId, E.intervalTypeId, E.isAutomatic, E.isPublished, E.publishNotes, E.headerNotes, E.isActive, E.remarks, SP.fromDate AS 'period_SD', CAST(CAST(CAST(EP.toDate AS date) AS varchar) 
                         + ' 23:59:59.00' AS varchar) AS 'period_ED', DATETIMEFROMPARTS(SS.year, SS.monthNo, 1, 0, 0, 0, 0) AS 'schedule_SD', DATEADD(SECOND, 59, DATEADD(MINUTE, 59, DATEADD(HOUR, 23, 
                         CAST(EOMONTH(DATETIMEFROMPARTS(ES.year, ES.monthNo, 1, 23, 59, 59, 0)) AS datetime)))) AS 'schedule_ED', CAST(CAST(CAST(E.fromDate AS date) AS varchar) + ' 00:00:00.00' AS varchar) AS 'date_SD', 
                         CAST(CAST(CAST(E.toDate AS date) AS varchar) + ' 23:59:59.00' AS varchar) AS 'date_ED'
FROM            dbo.executions AS E LEFT OUTER JOIN
                         dbo.periods AS SP ON SP.periodId = E.fromPeriodId LEFT OUTER JOIN
                         dbo.periods AS EP ON EP.periodId = E.toPeriodId LEFT OUTER JOIN
                         dbo.schedules AS SS ON SS.scheduleId = E.fromScheduleId LEFT OUTER JOIN
                         dbo.schedules AS ES ON ES.scheduleId = E.toScheduleId

GO

EXECUTE sp_addextendedproperty @name = N'MS_DiagramPane1', @value = N'[0E232FF0-B466-11cf-A24F-00AA00A3EFFF, 1.00]
Begin DesignProperties = 
   Begin PaneConfigurations = 
      Begin PaneConfiguration = 0
         NumPanes = 4
         Configuration = "(H (1[40] 4[20] 2[20] 3) )"
      End
      Begin PaneConfiguration = 1
         NumPanes = 3
         Configuration = "(H (1 [50] 4 [25] 3))"
      End
      Begin PaneConfiguration = 2
         NumPanes = 3
         Configuration = "(H (1 [50] 2 [25] 3))"
      End
      Begin PaneConfiguration = 3
         NumPanes = 3
         Configuration = "(H (4 [30] 2 [40] 3))"
      End
      Begin PaneConfiguration = 4
         NumPanes = 2
         Configuration = "(H (1 [56] 3))"
      End
      Begin PaneConfiguration = 5
         NumPanes = 2
         Configuration = "(H (2 [66] 3))"
      End
      Begin PaneConfiguration = 6
         NumPanes = 2
         Configuration = "(H (4 [50] 3))"
      End
      Begin PaneConfiguration = 7
         NumPanes = 1
         Configuration = "(V (3))"
      End
      Begin PaneConfiguration = 8
         NumPanes = 3
         Configuration = "(H (1[56] 4[18] 2) )"
      End
      Begin PaneConfiguration = 9
         NumPanes = 2
         Configuration = "(H (1 [75] 4))"
      End
      Begin PaneConfiguration = 10
         NumPanes = 2
         Configuration = "(H (1[66] 2) )"
      End
      Begin PaneConfiguration = 11
         NumPanes = 2
         Configuration = "(H (4 [60] 2))"
      End
      Begin PaneConfiguration = 12
         NumPanes = 1
         Configuration = "(H (1) )"
      End
      Begin PaneConfiguration = 13
         NumPanes = 1
         Configuration = "(V (4))"
      End
      Begin PaneConfiguration = 14
         NumPanes = 1
         Configuration = "(V (2))"
      End
      ActivePaneConfig = 0
   End
   Begin DiagramPane = 
      Begin Origin = 
         Top = 0
         Left = 0
      End
      Begin Tables = 
         Begin Table = "E"
            Begin Extent = 
               Top = 6
               Left = 38
               Bottom = 136
               Right = 229
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "SP"
            Begin Extent = 
               Top = 6
               Left = 267
               Bottom = 136
               Right = 437
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "EP"
            Begin Extent = 
               Top = 6
               Left = 475
               Bottom = 136
               Right = 645
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "SS"
            Begin Extent = 
               Top = 138
               Left = 38
               Bottom = 268
               Right = 208
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "ES"
            Begin Extent = 
               Top = 138
               Left = 246
               Bottom = 268
               Right = 416
            End
            DisplayFlags = 280
            TopColumn = 0
         End
      End
   End
   Begin SQLPane = 
   End
   Begin DataPane = 
      Begin ParameterDefaults = ""
      End
      Begin ColumnWidths = 9
         Width = 284
         Width = 1500
         Width = 1500
         Width = 1500
         Width = 1500
         Width = 1500
         Width = 1500
         Width = 1500
         Width = 1500
      End
   End
   Begin CriteriaPane = 
      Begin ColumnWidths = 11
         Column = 1440
         Alias = 900
         Table = 1170
         Outp', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'VIEW', @level1name = N'v_ExecutionDetails';


GO

EXECUTE sp_addextendedproperty @name = N'MS_DiagramPaneCount', @value = 2, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'VIEW', @level1name = N'v_ExecutionDetails';


GO

EXECUTE sp_addextendedproperty @name = N'MS_DiagramPane2', @value = N'ut = 720
         Append = 1400
         NewValue = 1170
         SortType = 1350
         SortOrder = 1410
         GroupBy = 1350
         Filter = 1350
         Or = 1350
         Or = 1350
         Or = 1350
      End
   End
End
', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'VIEW', @level1name = N'v_ExecutionDetails';


GO


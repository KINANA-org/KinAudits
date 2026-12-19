CREATE VIEW [dbo].[RPT_VisitLog_vw]
AS
SELECT        dbo.visits.visitId, dbo.employees.employeeName, dbo.schedules.monthNo, dbo.schedules.year, dbo.outlets.outletName, dbo.chains.chainName, 
                         dbo.districts.districtName, dbo.regions.regionName, dbo.cities.cityName, dbo.outlets.outletAddress, dbo.outletTypes.outletTypeName, dbo.outlets.outletTelNo, 
                         dbo.outlets.contactPerson, dbo.visits.assignedDate, dbo.visitDetails.endTime, dbo.outlets.outletId, dbo.outlets.chainId, dbo.outlets.outletTypeId, 
                         dbo.districts.districtId, dbo.regions.regionId, dbo.cities.cityId
FROM            dbo.visits INNER JOIN
                         dbo.visitDetails ON dbo.visits.visitId = dbo.visitDetails.visitId INNER JOIN
                         dbo.outlets ON dbo.visits.outletId = dbo.outlets.outletId INNER JOIN
                         dbo.outletTypes ON dbo.outlets.outletTypeId = dbo.outletTypes.outletTypeId INNER JOIN
                         dbo.districts ON dbo.outlets.districtId = dbo.districts.districtId INNER JOIN
                         dbo.regions ON dbo.districts.regionId = dbo.regions.regionId INNER JOIN
                         dbo.cities ON dbo.regions.cityId = dbo.cities.cityId INNER JOIN
                         dbo.employees ON dbo.visits.employeeId = dbo.employees.employeeId INNER JOIN
                         dbo.schedules ON dbo.visits.scheduleId = dbo.schedules.scheduleId INNER JOIN
                         dbo.chains ON dbo.outlets.chainId = dbo.chains.chainId

GO

EXECUTE sp_addextendedproperty @name = N'MS_DiagramPane1', @value = N'[0E232FF0-B466-11cf-A24F-00AA00A3EFFF, 1.00]
Begin DesignProperties = 
   Begin PaneConfigurations = 
      Begin PaneConfiguration = 0
         NumPanes = 4
         Configuration = "(H (1[27] 4[37] 2[3] 3) )"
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
         Begin Table = "visits"
            Begin Extent = 
               Top = 6
               Left = 38
               Bottom = 114
               Right = 189
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "visitDetails"
            Begin Extent = 
               Top = 6
               Left = 227
               Bottom = 114
               Right = 398
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "outlets"
            Begin Extent = 
               Top = 6
               Left = 436
               Bottom = 114
               Right = 596
            End
            DisplayFlags = 280
            TopColumn = 6
         End
         Begin Table = "outletTypes"
            Begin Extent = 
               Top = 6
               Left = 634
               Bottom = 114
               Right = 806
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "districts"
            Begin Extent = 
               Top = 114
               Left = 38
               Bottom = 222
               Right = 190
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "regions"
            Begin Extent = 
               Top = 114
               Left = 228
               Bottom = 222
               Right = 379
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "cities"
            Begin Extent = 
               Top = 114
               Left = 417
               Bottom = 222
               Right = 568
            End
            DisplayFlags =', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'VIEW', @level1name = N'RPT_VisitLog_vw';


GO

EXECUTE sp_addextendedproperty @name = N'MS_DiagramPaneCount', @value = 2, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'VIEW', @level1name = N'RPT_VisitLog_vw';


GO

EXECUTE sp_addextendedproperty @name = N'MS_DiagramPane2', @value = N' 280
            TopColumn = 0
         End
         Begin Table = "employees"
            Begin Extent = 
               Top = 114
               Left = 606
               Bottom = 222
               Right = 759
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "schedules"
            Begin Extent = 
               Top = 114
               Left = 797
               Bottom = 222
               Right = 948
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "chains"
            Begin Extent = 
               Top = 222
               Left = 38
               Bottom = 330
               Right = 189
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
      Begin ColumnWidths = 16
         Width = 284
         Width = 1500
         Width = 1500
         Width = 1500
         Width = 1500
         Width = 1500
         Width = 1500
         Width = 1500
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
         Output = 720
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
', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'VIEW', @level1name = N'RPT_VisitLog_vw';


GO


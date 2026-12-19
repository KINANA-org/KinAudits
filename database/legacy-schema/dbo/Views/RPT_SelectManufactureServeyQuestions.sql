CREATE VIEW [dbo].[RPT_SelectManufactureServeyQuestions]
AS
SELECT        TOP (100) PERCENT dbo.manufacturersSurveys.visitId, dbo.manufacturers.manufacturerId, dbo.manufacturers.manufacturerName, dbo.manufacturersQuestions.questionId, dbo.questions.questionShortText, 
                         dbo.manufacturersSurveys.answer, dbo.surveysQuestions.questionOrder, dbo.surveysQuestions.surveyId, dbo.brands.brandId, dbo.brands.brandName, dbo.manufacturers.manufacturerNameEN, 
                         dbo.questions.questionTextEN
FROM            dbo.manufacturersSurveys INNER JOIN
                         dbo.manufacturersQuestions ON dbo.manufacturersSurveys.surveyQuestionId = dbo.manufacturersQuestions.surveyQuestionId INNER JOIN
                         dbo.manufacturers ON dbo.manufacturersQuestions.manufacturerId = dbo.manufacturers.manufacturerId INNER JOIN
                         dbo.questions ON dbo.manufacturersQuestions.questionId = dbo.questions.questionId INNER JOIN
                         dbo.surveysQuestions ON dbo.questions.questionId = dbo.surveysQuestions.questionId INNER JOIN
                         dbo.brands ON dbo.manufacturers.manufacturerId = dbo.brands.manufacturerId
WHERE        (dbo.surveysQuestions.surveyId = 1)
ORDER BY dbo.surveysQuestions.questionOrder

GO

EXECUTE sp_addextendedproperty @name = N'MS_DiagramPane1', @value = N'[0E232FF0-B466-11cf-A24F-00AA00A3EFFF, 1.00]
Begin DesignProperties = 
   Begin PaneConfigurations = 
      Begin PaneConfiguration = 0
         NumPanes = 4
         Configuration = "(H (1[48] 4[8] 2[16] 3) )"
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
         Begin Table = "manufacturersSurveys"
            Begin Extent = 
               Top = 6
               Left = 38
               Bottom = 157
               Right = 204
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "manufacturersQuestions"
            Begin Extent = 
               Top = 3
               Left = 650
               Bottom = 96
               Right = 816
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "manufacturers"
            Begin Extent = 
               Top = 6
               Left = 423
               Bottom = 114
               Right = 631
            End
            DisplayFlags = 280
            TopColumn = 1
         End
         Begin Table = "questions"
            Begin Extent = 
               Top = 102
               Left = 242
               Bottom = 257
               Right = 411
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "surveysQuestions"
            Begin Extent = 
               Top = 96
               Left = 669
               Bottom = 208
               Right = 839
            End
            DisplayFlags = 280
            TopColumn = 0
         End
         Begin Table = "brands"
            Begin Extent = 
               Top = 148
               Left = 51
               Bottom = 277
               Right = 222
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
         Wid', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'VIEW', @level1name = N'RPT_SelectManufactureServeyQuestions';


GO

EXECUTE sp_addextendedproperty @name = N'MS_DiagramPaneCount', @value = 2, @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'VIEW', @level1name = N'RPT_SelectManufactureServeyQuestions';


GO

EXECUTE sp_addextendedproperty @name = N'MS_DiagramPane2', @value = N'th = 1500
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
', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'VIEW', @level1name = N'RPT_SelectManufactureServeyQuestions';


GO


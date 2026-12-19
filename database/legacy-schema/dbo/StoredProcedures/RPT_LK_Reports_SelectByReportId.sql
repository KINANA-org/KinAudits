


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_Reports_SelectByReportId]
@reportId				int
AS
BEGIN
SELECT        
		reportId, 
		reportName, 
		reportNameEN
FROM            
		reports
WHERE        
		(reportId = @reportId)
END

GO


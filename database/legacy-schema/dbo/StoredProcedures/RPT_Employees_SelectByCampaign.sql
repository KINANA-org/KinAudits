


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Employees_SelectByCampaign]
@campaignId		int
AS
Begin
SELECT DISTINCT employees.employeeId, employees.employeeName, employees.isActive
FROM            employees INNER JOIN
                         visits ON employees.employeeId = visits.employeeId INNER JOIN
                         campaignsVisits ON visits.visitId = campaignsVisits.visitId
WHERE        (employees.isActive = 1) AND (campaignsVisits.campaignId = @campaignId)
END

GO


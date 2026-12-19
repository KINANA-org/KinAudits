






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Reports_ActivateDeactivate]
@reportId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE reports SET reports.isActive = @isActive where reportId = @reportId  
END

GO


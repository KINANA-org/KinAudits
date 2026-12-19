






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Campaign_ActivateDeactivate]
@campaignId bigint,
@isActive bit
AS
BEGIN

	SET NOCOUNT ON;
	UPDATE campaigns SET campaigns.isActive = @isActive where campaigns.campaignId = @campaignId  
END

GO


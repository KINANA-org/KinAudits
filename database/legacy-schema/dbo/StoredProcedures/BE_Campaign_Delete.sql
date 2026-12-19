






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Campaign_Delete]
@campaignId bigint
AS
BEGIN

	SET NOCOUNT ON;
	delete from campaigns  where campaigns.campaignId = @campaignId  
END

GO


function createfigure(data)
% Create figure
%figure1 = figure;

% Create axes
%axes1 = axes('Parent',figure1);
%hold(axes1,'on');

% Create image
%image(data,'Parent',axes1,'CDataMapping','scaled');
%imagesc(data);
%colormap gray

%S = size(data);
% Uncomment the following line to preserve the X-limits of the axes
%xlim(axes1,[0.5 S(1)+0.5]);
% Uncomment the following line to preserve the Y-limits of the axes
%ylim(axes1,[0.5 S(2)+0.5]);
%box(axes1,'on');
%axis(axes1,'ij');
% Set the remaining axes properties
%set(axes1,'Layer','top');
% Create colorbar
%colorbar('peer',axes1);
figure();
imagesc(data);
%clim([1.0,15.0]); % comment this out when done
cb = colorbar;
%set(gca,'ColorScale','log')
%cb.TickLength = 0;
axis equal;
axis tight;